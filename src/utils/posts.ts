import { type CollectionEntry, getCollection } from 'astro:content';

type Post = CollectionEntry<'blog'>;

const DIGEST_PREFIXES = ['digest-', 'ai-digest-'];

export const isDigest = (post: Post) => DIGEST_PREFIXES.some((prefix) => post.id.startsWith(prefix));

const newestFirst = (a: Post, b: Post) => b.data.pubDate.valueOf() - a.data.pubDate.valueOf();

export async function getArticles() {
	return (await getCollection('blog')).filter((post) => !isDigest(post)).sort(newestFirst);
}

export async function getDigests() {
	return (await getCollection('blog')).filter(isDigest).sort(newestFirst);
}
