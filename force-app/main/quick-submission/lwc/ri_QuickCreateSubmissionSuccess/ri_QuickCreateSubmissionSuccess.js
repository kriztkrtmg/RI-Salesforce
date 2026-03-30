import { LightningElement, api, track } from 'lwc';

export default class Ri_QuickCreateSubmissionSuccess extends LightningElement {
    @api policy;
    @api isStatusPending = false;
    @api pendingMessage = null;

    @track confettiParticles = [];

    connectedCallback() {
        if (!this.isStatusPending) {
            this._generateConfettiParticles();
        }
    }

    get failureReasons() {
        if (!this.pendingMessage) {
            return [];
        }
        return this.pendingMessage
            .split('\n')
            .map((line) => line.trim())
            .filter((line) => line.length > 0);
    }

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
    }

    _generateConfettiParticles() {
        const colors = ['#ff6b6b', '#ffd93d', '#6bcb77', '#4d96ff', '#ff9a3c', '#c77dff', '#ff6bcd'];
        const particles = [];
        for (let i = 0; i < 90; i++) {
            const left = Math.random() * 100;
            const duration = (Math.random() * 3 + 3).toFixed(2);
            const delay = (Math.random() * 4).toFixed(2);
            const size = Math.random() * 8 + 4;
            const color = colors[Math.floor(Math.random() * colors.length)];
            const drift = (Math.random() * 100 - 50).toFixed(0);
            particles.push({
                id: `cp-${i}`,
                styleString: `left:${left.toFixed(1)}%;width:${size}px;height:${size}px;background-color:${color};animation-duration:${duration}s;animation-delay:${delay}s;--drift:${drift}px`
            });
        }
        this.confettiParticles = particles;
    }
}
