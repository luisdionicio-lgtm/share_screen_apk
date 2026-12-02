"""Silent synthetic video fixture for validating the native Android receiver.
Usage: python tools/lan_sender.py HOST PORT PIN
"""
import asyncio
import sys
import numpy as np
from aiohttp import ClientSession
from aiortc import RTCPeerConnection, RTCSessionDescription, RTCConfiguration, VideoStreamTrack
from aiortc.sdp import candidate_from_sdp
from av import VideoFrame

class TestPattern(VideoStreamTrack):
    def __init__(self): super().__init__(); self.count = 0
    async def recv(self):
        pts, base = await self.next_timestamp()
        image = np.zeros((720, 1280, 3), dtype=np.uint8)
        image[:, :426] = [0, 210, 235]
        image[:, 426:852] = [7, 13, 29]
        image[:, 852:] = [113, 59, 255]
        x = self.count * 12 % 1080
        image[280:440, x:x+200] = [255, 255, 255]
        self.count += 1
        frame = VideoFrame.from_ndarray(image, format='rgb24'); frame.pts = pts; frame.time_base = base
        return frame

async def main():
    host, port, pin = sys.argv[1:]
    pc = RTCPeerConnection(RTCConfiguration(iceServers=[])); pattern = TestPattern(); pc.addTrack(pattern)
    async with ClientSession() as session:
        async with session.ws_connect(f'http://{host}:{port}/screenlink') as ws:
            await ws.send_json({'type': 'pair', 'pin': pin})
            ready = await ws.receive_json(timeout=10)
            if ready['type'] != 'ready': raise RuntimeError(ready)
            await pc.setLocalDescription(await pc.createOffer())
            await ws.send_json({'type': 'offer', 'sdp': pc.localDescription.sdp})
            async def receive():
                async for msg in ws:
                    m = msg.json()
                    if m['type'] == 'answer': await pc.setRemoteDescription(RTCSessionDescription(m['sdp'], 'answer'))
                    elif m['type'] == 'candidate':
                        c = m['candidate']; raw = c.get('candidate', '')
                        if raw:
                            ice = candidate_from_sdp(raw.removeprefix('candidate:')); ice.sdpMid = c.get('sdpMid'); ice.sdpMLineIndex = c.get('sdpMLineIndex'); await pc.addIceCandidate(ice)
            reader = asyncio.create_task(receive())
            await asyncio.sleep(45)
            print('STATE', pc.connectionState, 'generated video frames', pattern.count, flush=True)
            await ws.send_json({'type': 'stop'})
            reader.cancel()
    await pc.close()
if __name__ == '__main__': asyncio.run(main())
