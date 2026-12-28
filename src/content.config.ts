import { defineCollection, reference } from 'astro:content';
import { glob } from 'astro/loaders';
import { z } from 'astro/zod';

const blog = defineCollection({
	// Load Markdown and MDX files in the `src/content/blog/` directory.
	loader: glob({ base: './src/content/blog', pattern: '**/*.{md,mdx}' }),
	// Type-check frontmatter using a schema
	schema: ({ image }) =>
		z.object({
			title: z.string(),
			description: z.string(),
			// Transform string to Date object
			pubDate: z.coerce.date(),
			updatedDate: z.coerce.date().optional(),
			heroImage: z.optional(image()),
			// Draft posts show up in `astro dev` only, never in a production build, RSS or search.
			draft: z.boolean().optional(),
			featured: z.boolean().optional(),
			series: z.string().optional(),
			seriesPart: z.number().optional(),
			// Lowercase, hyphenated slugs, e.g. `ai-agents`. Each one gets a page at /tags/<tag>/.
			tags: z.array(z.string()).default([]),
			// Author ids from `src/content/authors/`. Leave out for DEFAULT_AUTHOR (see src/consts.ts).
			authors: z.array(reference('authors')).nonempty().optional(),
		}),
});

// One JSON file per author in `src/content/authors/`; the file name is the author id.
const authors = defineCollection({
	loader: glob({ base: './src/content/authors', pattern: '*.json' }),
	schema: ({ image }) =>
		z.object({
			name: z.string(),
			bio: z.string(),
			avatar: image(),
			// http(s) only: a javascript: or data: URL here would render as a clickable link.
			links: z.array(z.object({ label: z.string(), url: z.url({ protocol: /^https?$/ }) })).default([]),
		}),
});

export const collections = { blog, authors };
