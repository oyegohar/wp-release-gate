// Fresh-eyes walkthrough: a full-page screenshot of every admin screen of the plugin, at desktop (1440) and phone
// (390) width, for a person (or an AI that can read images) to look at as a newcomer. Also records script errors,
// console errors and PHP notices shown on the page.
//
//   MENU=my-plugin node walkthrough.mjs <out dir>
//
// BASE (default http://localhost:8082), WP_USER / WP_PASS (admin / admin), STATE names the set (for example
// "empty" before any data, "data" after), POPUPS=keep shoots popups that are open on arrival before closing them.
import { mkdirSync, writeFileSync } from 'node:fs';
import { chromium, login, discover, closePopups, openPopup, settle, newPage, VIEWS, BASE } from './screens.mjs';

const OUT = ( process.argv[ 2 ] || 'walkthrough' ) + '/' + ( process.env.STATE || 'data' );
mkdirSync( OUT, { recursive: true } );

const browser = await chromium.launch();
const problems = [];
const shots = [];
let screens = [];
for ( const view of VIEWS ) {
	const { ctx, page } = await newPage( browser, view, problems );
	await login( page );
	if ( ! screens.length ) {
		screens = await discover( page );
	}
	for ( const s of screens ) {
		await page.goto( BASE + '/wp-admin/' + s.path, { waitUntil: 'load' } );
		await settle( page );
		if ( await openPopup( page ) ) {
			const file = `${ view.label }-${ s.name }-popup.png`;
			await page.screenshot( { path: `${ OUT }/${ file }` } );
			shots.push( file );
			await closePopups( page );
		}
		const body = await page.locator( '#wpbody-content' ).innerText().catch( () => '' );
		const php = body.match( /(Warning|Notice|Deprecated|Fatal error|Parse error):[^\n]{0,160}/ );
		if ( php ) {
			problems.push( `${ view.label } ${ s.name }: PHP message on the page: ${ php[ 0 ] }` );
		}
		const file = `${ view.label }-${ s.name }.png`;
		await page.screenshot( { path: `${ OUT }/${ file }`, fullPage: true } );
		shots.push( file );
	}
	await ctx.close();
}
await browser.close();

writeFileSync( `${ OUT }/walkthrough.md`, `# Walkthrough (${ process.env.STATE || 'data' })\n\n${ BASE }, ${ screens.length } screens at 1440 and 390 px.\n\n## Problems found by the browser\n${ problems.length ? problems.map( ( p ) => '- ' + p ).join( '\n' ) : 'None.' }\n\n## Screenshots\n${ shots.map( ( f ) => `- ${ f }` ).join( '\n' ) }\n` );
console.log( `${ screens.length } screens, ${ shots.length } screenshots in ${ OUT }` );
console.log( problems.length ? problems.join( '\n' ) : 'no script errors, console errors or PHP messages' );
process.exit( problems.length ? 1 : 0 );
