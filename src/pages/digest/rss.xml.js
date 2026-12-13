import rss from '@astrojs/rss';
import { SITE_TITLE } from '../../consts';
import { getDigests } from '../../utils/posts';

export async function GET(context) {
	const posts = await getDigests();
	return rss({
		title: `${SITE_TITLE} – Digest`,
		description: 'Generated roundups, reviewed by the owner.',
		site: context.site,
		items: posts.map((post) => ({
			title: post.data.title,
			description: post.data.description,
			pubDate: post.data.pubDate,
			link: `/blog/${post.id}/`,
		})),
	});
}
