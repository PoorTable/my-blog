import { type CollectionEntry, getCollection, getEntries } from 'astro:content';
import { DEFAULT_AUTHOR } from '../consts';

type Post = CollectionEntry<'blog'>;

// Drafts (`draft: true`) are shown in `astro dev` only; production builds leave them out everywhere.
export const isPublished = (post: Post) => !import.meta.env.PROD || !post.data.draft;

export const getPosts = async () => (await getCollection('blog')).filter(isPublished);

const DIGEST_PREFIXES = ['digest-', 'ai-digest-'];

export const isDigest = (post: Post) => DIGEST_PREFIXES.some((prefix) => post.id.startsWith(prefix));

const newestFirst = (a: Post, b: Post) => b.data.pubDate.valueOf() - a.data.pubDate.valueOf();

export async function getArticles() {
	return (await getPosts()).filter((post) => !isDigest(post)).sort(newestFirst);
}

export async function getDigests() {
	return (await getPosts()).filter(isDigest).sort(newestFirst);
}

export async function getPostAuthors(post: Post) {
	const refs = post.data.authors ?? [{ collection: 'authors' as const, id: DEFAULT_AUTHOR }];
	return getEntries(refs);
}

export async function getPostsByAuthor(authorId: string) {
	return (await getArticles()).filter((post) =>
		(post.data.authors?.map((a) => a.id) ?? [DEFAULT_AUTHOR]).includes(authorId),
	);
}

export async function getTags() {
	const counts = new Map<string, number>();
	for (const post of await getArticles()) {
		for (const tag of post.data.tags) counts.set(tag, (counts.get(tag) ?? 0) + 1);
	}
	return [...counts].map(([tag, count]) => ({ tag, count })).sort((a, b) => a.tag.localeCompare(b.tag));
}
