const BROWSER_PATTERNS = [
    { name: 'Edge', regex: /Edg\/(\d+)/ },
    { name: 'Opera', regex: /OPR\/(\d+)/ },
    { name: 'Chrome', regex: /Chrome\/(\d+)/, exclude: [/Edg\//, /OPR\//] },
    { name: 'Firefox', regex: /Firefox\/(\d+)/ },
    { name: 'Safari', regex: /Version\/(\d+)/, require: [/Safari\//], exclude: [/Chrome\//] },
    { name: 'Internet Explorer', regex: /MSIE (\d+)/ },
    { name: 'Internet Explorer', regex: /rv:(\d+)/, require: [/Trident\//] }
];

export function parseBrowser(ua = '') {
    for (const pattern of BROWSER_PATTERNS) {
        if (pattern.require && !pattern.require.every(rx => rx.test(ua))) {
            continue;
        }
        if (pattern.exclude && pattern.exclude.some(rx => rx.test(ua))) {
            continue;
        }
        const match = ua.match(pattern.regex);
        if (match) {
            return { browser: pattern.name, version: match[1] || 'Unknown' };
        }
    }
    return { browser: 'Unknown', version: 'Unknown' };
}

export function detectOSFromUA(ua = '') {
    const normalized = ua.toLowerCase();
    if (normalized.includes('windows')) return 'Windows';
    if (normalized.includes('macintosh') && !normalized.includes('iphone') && !normalized.includes('ipad')) return 'macOS';
    if (normalized.includes('android')) return 'Android';
    if (/iphone|ipad|ipod/.test(normalized)) return 'iOS';
    if (normalized.includes('linux')) return 'Linux';
    if (normalized.includes('cros')) return 'Chrome OS';
    return 'Unknown';
}

export function getDeviceType(formFactor = '', width = 0) {
    const ff = (formFactor || '').toLowerCase();

    switch (ff) {
        case 'large':
            return 'Desktop';
        case 'medium':
            return 'Tablet';
        case 'small':
            return 'Mobile';
        default:
            // Fallback using width
            if (width >= 1024) return 'Desktop';
            if (width >= 768) return 'Tablet';
            return 'Mobile';
    }
}