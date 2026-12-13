// @ts-check

import { satteri } from '@astrojs/markdown-satteri';
import mdx from '@astrojs/mdx';
import sitemap from '@astrojs/sitemap';
import { defineConfig, fontProviders } from 'astro/config';
import { safeLinks } from './src/utils/safeLinks.mjs';

// https://astro.build/config
export default defineConfig({
	// SITE_URL (a build variable on the host) overrides this, e.g. for a preview address.
	site: process.env.SITE_URL ?? 'https://poortable.dev',
	integrations: [mdx(), sitemap()],
	// MDX uses this processor too, so the plugin covers .md and .mdx posts.
	markdown: {
		processor: satteri({ hastPlugins: [safeLinks] }),
	},
	// Hash-based CSP in a <meta> tag on every page. frame-ancestors can't go in <meta>: see public/_headers.
	security: {
		csp: {
			directives: [
				"default-src 'self'",
				"img-src 'self' data:",
				"font-src 'self'",
				"connect-src 'self' https://cloudflareinsights.com",
				'frame-src https://challenges.cloudflare.com https://giscus.app',
				"object-src 'none'",
				"base-uri 'self'",
				"form-action 'self'",
			],
			// Shiki code blocks (and Pagefind UI) use inline styles. Scripts stay hash-only.
			styleDirective: {
				resources: ["'self'", "'unsafe-inline'"],
			},
			scriptDirective: {
				resources: [
					"'self'",
					// Pagefind search runs WebAssembly.
					"'wasm-unsafe-eval'",
					'https://challenges.cloudflare.com',
					'https://giscus.app',
					'https://static.cloudflareinsights.com',
				],
			},
		},
	},
	fonts: [
		{
			provider: fontProviders.local(),
			name: 'Atkinson',
			cssVariable: '--font-atkinson',
			fallbacks: ['sans-serif'],
			options: {
				variants: [
					{
						src: ['./src/assets/fonts/atkinson-regular.woff'],
						weight: 400,
						style: 'normal',
						display: 'swap',
					},
					{
						src: ['./src/assets/fonts/atkinson-bold.woff'],
						weight: 700,
						style: 'normal',
						display: 'swap',
					},
				],
			},
		},
	],
});
