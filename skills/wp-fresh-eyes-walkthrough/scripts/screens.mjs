// Shared by walkthrough.mjs and a11y-scan.mjs: log in, find the plugin's admin screens, close popups.
//
// Which screens: every wp-admin link in the admin menu whose `page=` starts with MENU (default: the plugin slug),
// plus every tab link (`&tab=`) found on those screens. Add more with EXTRA="options-general.php?page=x,tools.php?page=y".
import { createRequire } from 'node:module';

const require = createRequire( import.meta.url );
export const { chromium } = require( 'playwright' );
export const AXE_PATH = require.resolve( 'axe-core/axe.min.js' );

export const BASE = ( process.env.BASE || 'http://localhost:8082' ).replace( /\/$/, '' );
export const MENU = process.env.MENU || '';
// Where the plugin's own content is; core's Screen Options, Help and update nags are left out.
export const CONTENT = process.env.CONTENT || '#wpbody-content';
export const EXCLUDE = [ '#screen-meta', '#screen-meta-links', '.update-nag', ...( process.env.EXCLUDE ? process.env.EXCLUDE.split( ',' ) : [] ) ];
// Buttons that close a welcome, "What's new" or tour popup, tried in order (comma-separated CSS or Playwright selectors).
const CLOSERS = ( process.env.CLOSE || 'button:has-text("Skip"),button:has-text("Got it"),button:has-text("Close"),button:has-text("Dismiss"),.notice-dismiss' ).split( ',' );

export async function login( page ) {
	await page.goto( BASE + '/wp-login.php' );
	await page.waitForTimeout( 800 ); // wp-login.php empties the password field just after it loads.
	await page.fill( '#user_login', process.env.WP_USER || 'admin' );
	await page.fill( '#user_pass', process.env.WP_PASS || 'admin' );
	await Promise.all( [ page.waitForURL( /wp-admin/ ), page.click( '#wp-submit' ) ] );
}

export async function discover( page ) {
	if ( ! MENU && ! process.env.EXTRA ) {
		throw new Error( 'Set MENU to the start of your admin pages\' page= slug (for example MENU=my-plugin), or EXTRA to a list of screens.' );
	}
	await page.goto( BASE + '/wp-admin/', { waitUntil: 'load' } );
	const screens = new Map();
	if ( MENU ) {
		const links = await page.$$eval( '#adminmenu a[href*="page="]', ( as ) => as.map( ( a ) => a.href ) );
		for ( const href of links ) {
			const url = new URL( href );
			if ( ( url.searchParams.get( 'page' ) || '' ).startsWith( MENU ) ) {
				screens.set( url.pathname.replace( /.*\/wp-admin\//, '' ) + url.search, url.searchParams.get( 'page' ) );
			}
		}
	}
	for ( const extra of ( process.env.EXTRA || '' ).split( ',' ).filter( Boolean ) ) {
		screens.set( extra, extra.replace( /.*page=/, '' ) );
	}
	// Tabs on each screen.
	for ( const [ path, name ] of [ ...screens ] ) {
		await page.goto( BASE + '/wp-admin/' + path, { waitUntil: 'load' } );
		const tabs = await page.$$eval( `${ CONTENT } a[href*="tab="]`, ( as ) => as.map( ( a ) => a.href ) );
		for ( const href of tabs ) {
			const url = new URL( href );
			if ( url.searchParams.get( 'page' ) === new URL( BASE + '/wp-admin/' + path ).searchParams.get( 'page' ) ) {
				screens.set( url.pathname.replace( /.*\/wp-admin\//, '' ) + url.search, name + '-' + url.searchParams.get( 'tab' ) );
			}
		}
	}
	if ( ! screens.size ) {
		throw new Error( `No admin screens found for MENU=${ MENU }: is the plugin active, and does its menu use page=${ MENU }…?` );
	}
	return [ ...screens ].map( ( [ path, name ] ) => ( { path, name: name.replace( /[^a-z0-9_-]+/gi, '-' ) } ) );
}

export async function openPopup( page ) {
	const dialog = page.locator( '[role="dialog"]:visible, [aria-modal="true"]:visible' ).first();
	return ( await dialog.isVisible().catch( () => false ) ) ? dialog : null;
}

export async function closePopups( page ) {
	for ( let round = 0; round < 3 && ( await openPopup( page ) ); round++ ) {
		let closed = false;
		for ( const sel of CLOSERS ) {
			const l = page.locator( `[role="dialog"] ${ sel }, [aria-modal="true"] ${ sel }` ).first();
			if ( await l.isVisible().catch( () => false ) ) {
				await l.click().catch( () => {} );
				await page.waitForTimeout( 300 );
				closed = true;
				break;
			}
		}
		if ( ! closed ) {
			await page.keyboard.press( 'Escape' );
			await page.waitForTimeout( 300 );
		}
	}
}

export async function settle( page ) {
	await page.evaluate( () => document.fonts.ready );
	await page.waitForTimeout( Number( process.env.SETTLE || 1200 ) );
}

export const VIEWS = [
	{ label: 'desktop', width: 1440, height: 900 },
	{ label: 'phone', width: 390, height: 844, isMobile: true, hasTouch: true },
];

export async function newPage( browser, view, problems ) {
	const ctx = await browser.newContext( { viewport: { width: view.width, height: view.height }, isMobile: !! view.isMobile, hasTouch: !! view.hasTouch } );
	// Keep the run local and repeatable: no avatars, videos or WordPress.org calls.
	await ctx.route( /gravatar\.com|youtube\.com|ytimg\.com|wordpress\.org|w\.org/, ( r ) => r.abort() );
	const page = await ctx.newPage();
	page.setDefaultTimeout( 60000 );
	page.on( 'pageerror', ( e ) => problems.push( `${ view.label } ${ page.url() }: script error: ${ e.message }` ) );
	page.on( 'console', ( m ) => {
		if ( 'error' === m.type() && ! /Failed to load resource/.test( m.text() ) ) {
			problems.push( `${ view.label } ${ page.url() }: console error: ${ m.text().slice( 0, 200 ) }` );
		}
	} );
	return { ctx, page };
}
