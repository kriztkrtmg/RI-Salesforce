function convertToParagraphBasedHtml(rawHtml) {
    const parser = new DOMParser();
    const doc = parser.parseFromString(rawHtml, 'text/html');
    const result = [];

    // Helper to wrap in <p style="text-align: ...;">
    const createP = (content, align = 'left') => {
        const p = document.createElement('p');
        p.setAttribute('style', `text-align: ${align};`);
        if (typeof content === 'string') {
            p.innerHTML = content;
        } else {
            p.appendChild(content);
        }
        return p.outerHTML;
    };

    // Traverse and flatten the HTML
    const traverse = (node, parentAlign = 'left') => {
        node.childNodes.forEach(child => {
            if (child.nodeType === Node.ELEMENT_NODE) {
                const tag = child.tagName.toLowerCase();

                // Get text-align if available
                const style = child.getAttribute('style') || '';
                const alignMatch = style.match(/text-align:\s*(\w+)/i);
                const align = alignMatch ? alignMatch[1] : parentAlign;

                if (tag === 'img') {
                    result.push(createP(child.cloneNode(true), align));
                } else if (tag === 'br') {
                    result.push(createP('<br>', align));
                } else if (tag === 'p') {
                    result.push(createP(child.innerHTML, align));
                } else {
                    // For div, span, etc., traverse further
                    traverse(child, align);
                }
            } else if (child.nodeType === Node.TEXT_NODE && child.textContent.trim()) {
                result.push(createP(child.textContent.trim(), parentAlign));
            }
        });
    };

    traverse(doc.body);
    return result.join('\n');
}

export { convertToParagraphBasedHtml };