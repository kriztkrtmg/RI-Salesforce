/*
 * workaround for DocuSeal builder.js multi-document upload inside Salesforce.
 *
 * builder.js's upload handler is `async upload({ path: e } = {})` and the file input is bound as
 * `onChange: (...e) => upload(...e)`, so it receives the DOM change Event and destructures
 * `e = event.path`. `Event.path` is a legacy, non-standard alias for the composed path. On standard
 * browsers it is `undefined` (so the builder correctly falls back to its real `uploadUrl`), but
 * Salesforce's synthetic shadow DOM / Lightning Web Security re-populates `event.path` with a node
 * array. The builder then POSTs to a malformed URL (".../embed[object HTMLInputElement],...,
 * [object ShadowRoot]") which fails CORS, so added documents never upload.
 *
 * Neutralizing `event.path` (returning undefined) makes the builder fall back to `uploadUrl`
 * (`/templates/{id}/documents`) and upload correctly. This must run in the page's main realm
 * (loaded as a <script> like builder.js), not the LWC sandbox, to affect the events the builder reads.
 *
 * Remove this once DocuSeal hardens builder.js (e.g. guards the upload path to a string). Modern
 * code uses Event.composedPath(); the legacy `path` alias is effectively unused, so neutralizing it
 * is low-risk.
 */
(function () {
    try {
        Object.defineProperty(Event.prototype, 'path', {
            configurable: true,
            get: function () {
                return undefined;
            }
        });
    } catch (e) {
        /* event.path is not overridable in this environment - nothing we can do here */
    }
})();
