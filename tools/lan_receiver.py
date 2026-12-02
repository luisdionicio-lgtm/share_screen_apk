"""Diagnostic receiver: pip install aiohttp aiortc zeroconf; python tools/lan_receiver.py.
Uses the same ScreenLink signaling protocol as the Android TV receiver.
Does not claim to test a physical TV decoder. Saves a received frame locally.
"""
import asyncio
import json
import os
import secrets
import socket
import time
from aiohttp import web
from aiortc import RTCPeerConnection, RTCSessionDescription, RTCConfiguration
from aiortc.sdp import candidate_from_sdp
from zeroconf import Zeroconf, ServiceInfo

PIN = os.environ.get('SCREENLINK_TEST_PIN', f'{secrets.randbelow(900000)+100000}')
PORT = 8765
peers = set()
COUNTS = {'video': 0, 'audio': 0, 'audio_peak': 0}

async def consume(track):
    import numpy as np
    try:
        while True:
            frame = await track.recv()
            COUNTS[track.kind] += 1
            if track.kind == 'video':
                if COUNTS['video'] == 1:
                    frame.to_image().save('/tmp/screenlink-received.png')
                    print('VIDEO', frame.width, frame.height, flush=True)
            else:
                peak = int(np.abs(frame.to_ndarray().astype('int32')).max())
                COUNTS['audio_peak'] = max(COUNTS['audio_peak'], peak)
            if COUNTS[track.kind] % 150 == 0:
                print(json.dumps(COUNTS), flush=True)
    except Exception as e:
        print('TRACK ENDED', track.kind, str(e), json.dumps(COUNTS), flush=True)

async def handle(request):
    ws = web.WebSocketResponse(heartbeat=15)
    await ws.prepare(request)
    pc = None
    try:
        hello = await ws.receive_json(timeout=10)
        if hello != {'type': 'pair', 'pin': PIN}:
            await ws.send_json({'type': 'error', 'message': 'PIN incorrecto'})
            await ws.close(); return ws
        pc = RTCPeerConnection(RTCConfiguration(iceServers=[])); peers.add(pc)
        @pc.on('track')
        def track(t): asyncio.create_task(consume(t))
        @pc.on('connectionstatechange')
        async def state(): print('STATE', pc.connectionState, flush=True)
        await ws.send_json({'type': 'ready'})
        async for msg in ws:
            if msg.type != web.WSMsgType.TEXT: break
            m = json.loads(msg.data)
            if m['type'] == 'offer':
                await pc.setRemoteDescription(RTCSessionDescription(m['sdp'], 'offer'))
                await pc.setLocalDescription(await pc.createAnswer())
                await ws.send_json({'type': 'answer', 'sdp': pc.localDescription.sdp})
            elif m['type'] == 'candidate':
                c = m['candidate']; raw = c.get('candidate', '')
                if raw:
                    ice = candidate_from_sdp(raw.removeprefix('candidate:'))
                    ice.sdpMid = c.get('sdpMid'); ice.sdpMLineIndex = c.get('sdpMLineIndex')
                    await pc.addIceCandidate(ice)
            elif m['type'] == 'stop': break
    except Exception as e: print('ERROR', repr(e), flush=True)
    finally:
        if pc: await pc.close(); peers.discard(pc)
        await ws.close()
    return ws

async def health(request): return web.json_response(COUNTS)

if __name__ == '__main__':
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); probe.connect(('192.168.18.59', 9)); ip = probe.getsockname()[0]; probe.close()
    info = ServiceInfo('_screenlink._tcp.local.', 'ScreenLink Mac prueba._screenlink._tcp.local.', addresses=[socket.inet_aton(ip)], port=PORT, properties={'version': '1'}, server='screenlink-test.local.')
    zc = Zeroconf(); zc.register_service(info)
    print(f'RECEPTOR {ip}:{PORT} PIN {PIN}', flush=True)
    app = web.Application(); app.router.add_get('/screenlink', handle); app.router.add_get('/health', health)
    try: web.run_app(app, host='0.0.0.0', port=PORT)
    finally: zc.unregister_service(info); zc.close()
