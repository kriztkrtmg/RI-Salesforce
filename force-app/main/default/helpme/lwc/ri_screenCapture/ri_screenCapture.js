import { LightningElement, api } from 'lwc';

export default class RiScreenCapture extends LightningElement {
    downscaleCanvas(srcCanvas, maxWidth = 1280, maxHeight = 720) {
        const scale = Math.min(maxWidth / srcCanvas.width, maxHeight / srcCanvas.height, 1);
        if (scale === 1) return srcCanvas;
        const w = Math.round(srcCanvas.width * scale);
        const h = Math.round(srcCanvas.height * scale);
        const dst = document.createElement('canvas');
        dst.width = w;
        dst.height = h;
        dst.getContext('2d').drawImage(srcCanvas, 0, 0, w, h);
        return dst;
    }

    @api
    async captureScreenshot() {
        try {
            if (navigator.mediaDevices && navigator.mediaDevices.getDisplayMedia) {
                return await this.captureScreenNative();
            }
            throw new Error('Native screen capture API is not supported in this browser');
        } catch (error) {
            console.error('Screenshot capture error:', error);
            const message = error?.message || 'Unknown error while capturing screenshot';
            throw new Error('Unable to take screenshot: ' + message);
        }
    }

    @api
    createScreenshotHtml(base64Image) {
        if (!base64Image) {
            return '';
        }

        let cleanBase64 = base64Image;
        if (base64Image.startsWith('data:image')) {
            cleanBase64 = base64Image.substring(base64Image.indexOf(',') + 1);
        }

        return '<img src="data:image/png;base64,' + cleanBase64 + '" ' +
               'alt="HelpMe Screenshot" ' +
               'style="max-width: 100%; height: auto; border: 1px solid #ddd; border-radius: 4px;"/>';
    }

    async captureScreenNative() {
        const stream = await navigator.mediaDevices.getDisplayMedia({
            video: {
                width: { ideal: window.innerWidth, max: window.screen.width },
                height: { ideal: window.innerHeight, max: window.screen.height },
                frameRate: { ideal: 30, max: 30 }
            },
            audio: false,
            preferCurrentTab: true
        });

        try {
            const track = stream.getVideoTracks()[0];
            const hasImageCapture = 'ImageCapture' in window;
            const hasGrabFrame = hasImageCapture && ImageCapture.prototype.grabFrame;
            let canvas;

            if (hasGrabFrame) {
                try {
                    const imageCapture = new ImageCapture(track);
                    const bitmap = await imageCapture.grabFrame();
                    canvas = document.createElement('canvas');
                    canvas.width = bitmap.width;
                    canvas.height = bitmap.height;
                    canvas.getContext('2d').drawImage(bitmap, 0, 0);
                } catch (grabFrameError) {
                    console.warn('grabFrame() failed, falling back to video element method:', grabFrameError);
                    canvas = await this.captureFrameFromVideo(track);
                }
            } else {
                canvas = await this.captureFrameFromVideo(track);
            }

            // Optional compression: downscale + JPEG quality
            const scaled = this.downscaleCanvas(canvas, 1024, 720);
            const quality = 0.6; // 0–1, lower = smaller
            const dataUrl = scaled.toDataURL('image/jpeg', quality);
            const base64 = dataUrl.split(',')[1];

            return base64;
        } finally {
            stream.getTracks().forEach(t => t.stop());
        }
    }

    captureFrameFromVideo(track) {
        return new Promise((resolve, reject) => {
            const video = document.createElement('video');
            video.autoplay = true;
            video.playsInline = true;
            video.muted = true;
            const stream = new MediaStream([track]);
            video.srcObject = stream;

            const cleanup = () => {
                video.srcObject = null;
                stream.getTracks().forEach(t => t.stop());
            };

            video.onloadedmetadata = () => {
                video.onplaying = () => {
                    setTimeout(() => {
                        try {
                            const canvas = document.createElement('canvas');
                            canvas.width = video.videoWidth;
                            canvas.height = video.videoHeight;
                            canvas.getContext('2d').drawImage(video, 0, 0);
                            cleanup();
                            resolve(canvas);
                        } catch (error) {
                            cleanup();
                            reject(error);
                        }
                    }, 100);
                };
                video.play().catch(error => {
                    cleanup();
                    reject(error);
                });
            };

            video.onerror = event => {
                cleanup();
                reject(new Error('Video capture error: ' + event?.message));
            };
        });
    }
}