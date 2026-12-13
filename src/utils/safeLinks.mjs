// Markdown/MDX hast plugin: drops URL attributes whose scheme isn't safe (javascript:, data:, vbscript:, …).
// Runs after the parser has decoded character references, so `javascript&#58;` is caught too.
const URL_ATTRS = ['href', 'src', 'action', 'formAction', 'formaction', 'poster', 'xlinkHref', 'xLinkHref'];
// Relative URLs, fragments, queries and these schemes are allowed.
const SAFE_SCHEMES = new Set(['http:', 'https:', 'mailto:', 'tel:']);

export function isSafeUrl(value) {
	// Browsers ignore ASCII whitespace and control characters when reading a scheme.
	// eslint-disable-next-line no-control-regex
	const url = String(value).replace(/[\u0000- \u007f-\u009f]/g, '');
	const scheme = /^([a-z][a-z0-9+.-]*):/i.exec(url);
	return !scheme || SAFE_SCHEMES.has(scheme[1].toLowerCase() + ':');
}

export const safeLinks = {
	name: 'safe-links',
	// filter: [] visits every element / JSX component.
	element: {
		filter: [],
		visit(node, ctx) {
			for (const key of URL_ATTRS) {
				const value = node.properties?.[key];
				if (value != null && !isSafeUrl(value)) ctx.setProperty(node, key, undefined);
			}
		},
	},
	mdxJsxFlowElement: { filter: [], visit: checkJsx },
	mdxJsxTextElement: { filter: [], visit: checkJsx },
};

function checkJsx(node, ctx) {
	const attrs = node.attributes ?? [];
	const kept = attrs.filter(
		(attr) =>
			!(attr.type === 'mdxJsxAttribute' && URL_ATTRS.includes(attr.name) && typeof attr.value === 'string' && !isSafeUrl(attr.value)),
	);
	if (kept.length !== attrs.length) ctx.setField(node, 'attributes', kept);
}
