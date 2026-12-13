// Cloudflare Worker: handles /api/* only; everything else is served as static assets.
// Dashboard settings (nothing secret lives in the repo):
//   TURNSTILE_SITE_KEY   (variable)  public Turnstile site key
//   TURNSTILE_SECRET_KEY (secret)    Turnstile secret key
//   CONTACT_TO           (variable)  recipient, must be verified in Email Routing
//   CONTACT_FROM         (variable)  sender address on this domain, e.g. a no-reply address
// CONTACT_LIMITER (wrangler.jsonc) caps messages per visitor IP; without it the form still works.
import { EmailMessage } from 'cloudflare:email';

const json = (body, status = 200) =>
	Response.json(body, {
		status,
		headers: { 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' },
	});

const clean = (s) => String(s ?? '').replace(/[\r\n]+/g, ' ').trim();
const b64 = (s) => {
	const bytes = new TextEncoder().encode(s);
	let bin = '';
	for (const b of bytes) bin += String.fromCharCode(b);
	return btoa(bin).replace(/(.{76})/g, '$1\r\n');
};

async function handleContact(request, env) {
	if (request.method === 'GET') return json({ siteKey: env.TURNSTILE_SITE_KEY ?? null });
	if (request.method !== 'POST') return json({ error: 'Method not allowed.' }, 405);

	const ip = request.headers.get('CF-Connecting-IP') ?? '';
	if (env.CONTACT_LIMITER) {
		const { success } = await env.CONTACT_LIMITER.limit({ key: ip || 'unknown' });
		if (!success) return json({ error: 'Too many messages. Please try again in a minute.' }, 429);
	}

	let form;
	try {
		form = await request.formData();
	} catch {
		return json({ error: 'Invalid request.' }, 400);
	}

	// Honeypot: real visitors never fill this in. Pretend success to bots.
	if (clean(form.get('website'))) return json({ ok: true });

	const name = clean(form.get('name'));
	const email = clean(form.get('email'));
	const message = String(form.get('message') ?? '').trim();
	if (!name || !email || !message) return json({ error: 'Please fill in name, email and message.' }, 400);
	if (name.length > 100 || email.length > 254 || message.length > 5000) {
		return json({ error: 'One of the fields is too long.' }, 400);
	}
	if (!/^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/.test(email)) {
		return json({ error: 'Please enter a valid email address.' }, 400);
	}

	if (!env.TURNSTILE_SECRET_KEY || !env.CONTACT_TO || !env.CONTACT_FROM || !env.SEND_EMAIL) {
		return json({ error: 'The contact form is not configured yet.' }, 503);
	}

	const token = clean(form.get('cf-turnstile-response'));
	if (!token) return json({ error: 'Please complete the spam check.' }, 400);
	const verify = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
		method: 'POST',
		body: new URLSearchParams({
			secret: env.TURNSTILE_SECRET_KEY,
			response: token,
			remoteip: ip,
		}),
	});
	const result = await verify.json().catch(() => ({}));
	// The token must come from a widget on this site, not another site using the same key.
	if (!result.success || result.hostname !== new URL(request.url).hostname) {
		return json({ error: 'The spam check failed. Please try again.' }, 400);
	}

	const raw = [
		`From: Contact form <${env.CONTACT_FROM}>`,
		`To: ${env.CONTACT_TO}`,
		`Reply-To: ${email}`,
		`Subject: =?UTF-8?B?${b64('Contact form: ' + name).replace(/\r\n/g, '')}?=`,
		`Message-ID: <${crypto.randomUUID()}@${env.CONTACT_FROM.split('@')[1]}>`,
		`Date: ${new Date().toUTCString()}`,
		'MIME-Version: 1.0',
		'Content-Type: text/plain; charset=UTF-8',
		'Content-Transfer-Encoding: base64',
		'',
		b64(`From: ${name} <${email}>\n\n${message}`),
	].join('\r\n');

	try {
		await env.SEND_EMAIL.send(new EmailMessage(env.CONTACT_FROM, env.CONTACT_TO, raw));
	} catch {
		return json({ error: 'Could not send your message. Please try again later.' }, 502);
	}
	return json({ ok: true });
}

export default {
	async fetch(request, env) {
		const { pathname } = new URL(request.url);
		if (pathname === '/api/contact') return handleContact(request, env);
		return json({ error: 'Not found.' }, 404);
	},
};
