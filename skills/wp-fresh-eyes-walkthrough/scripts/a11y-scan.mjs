// Accessibility scan of every admin screen of the plugin with axe-core (WCAG 2.0/2.1/2.2, levels A and AA), at
// desktop (1440) and phone (390) width. It finds what screenshots can't show: missing or mismatched accessible
// names, controls nested in controls, broken ARIA, measured colour contrast. Popups open on arrival (welcome,
// "What's new", tours) are scanned before they are closed.
//
//   MENU=my-plugin node a11y-scan.mjs <out dir>
//
// BASE (default http://localhost:8082), CONTENT (default #wpbody-content), EXCLUDE (extra CSS selectors to skip),
// STATE names the set. Writes <out>/<STATE>/a11y.json and a11y.md; exits 1 on any serious or critical violation.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { chromium, AXE_PATH, login, discover, closePopups, openPopup, settle, newPage, VIEWS, BASE, CONTENT, EXCLUDE } from './screens.mjs';

const AXE = readFileSync( AXE_PATH, 'utf8' );
const AXE_VERSION = JSON.parse( readFileSync( AXE_PATH.replace( /axe\.min\.js$/, 'package.json' ), 'utf8' ) ).version;
const OUT = ( process.argv[ 2 ] || 'a11y' ) + '/' + ( process.env.STATE || 'data' );
const TAGS = [ 'wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa' ];
mkdirSync( OUT, { recursive: true } );

async function scan( page, include ) {
	if ( ! ( await page.evaluate( () => !! window.axe ) ) ) {
		await page.addScriptTag( { content: AXE } );
	}
	return page.evaluate(
		async ( { include, exclude, tags } ) => {
			const r = await window.axe.run( { include: [ include ], exclude: exclude.map( ( e ) => [ e ] ) }, { runOnly: { type: 'tag', values: tags }, resultTypes: [ 'violations' ] } );
			return r.violations.map( ( v ) => ( {
				id: v.id,
				impact: v.impact,
				help: v.help,
				helpUrl: v.helpUrl,
				nodes: v.nodes.map( ( n ) => ( { target: n.target.join( ' ' ), html: n.html.slice( 0, 200 ), summary: n.failureSummary } ) ),
			} ) );
		},
		{ include, exclude: EXCLUDE, tags: TAGS }
	);
}

const browser = await chromium.launch();
const problems = [];
const results = [];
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
			results.push( { screen: s.name + ' (popup)', view: view.label, violations: await scan( page, '[role="dialog"], [aria-modal="true"]' ) } );
			await closePopups( page );
		}
		results.push( { screen: s.name, view: view.label, violations: await scan( page, CONTENT ) } );
	}
	await ctx.close();
}
await browser.close();

// One entry per rule, with every screen and element it was found on.
const rules = new Map();
for ( const r of results ) {
	for ( const v of r.violations ) {
		const g = rules.get( v.id ) || { id: v.id, impact: v.impact, help: v.help, helpUrl: v.helpUrl, hits: [] };
		for ( const n of v.nodes ) {
			g.hits.push( { screen: r.screen, view: r.view, target: n.target, html: n.html } );
		}
		rules.set( v.id, g );
	}
}
const order = { critical: 0, serious: 1, moderate: 2, minor: 3 };
const sorted = [ ...rules.values() ].sort( ( a, b ) => order[ a.impact ] - order[ b.impact ] || b.hits.length - a.hits.length );
const blocking = sorted.filter( ( g ) => 'critical' === g.impact || 'serious' === g.impact );

let md = `# Accessibility scan (${ process.env.STATE || 'data' })\n\n${ BASE }: ${ screens.length } screens, ${ results.length } scans at 1440 and 390 px, axe-core ${ AXE_VERSION }, ${ TAGS.join( ', ' ) }.\n\n`;
md += sorted.length ? '| Impact | Rule | Elements | Screens |\n|---|---|---|---|\n' : 'No violations.\n';
for ( const g of sorted ) {
	md += `| ${ g.impact } | [${ g.id }](${ g.helpUrl }): ${ g.help } | ${ g.hits.length } | ${ new Set( g.hits.map( ( h ) => h.screen ) ).size } |\n`;
}
for ( const g of sorted ) {
	md += `\n## ${ g.impact }: ${ g.id }\n${ g.help }\n\n`;
	const seen = new Set();
	for ( const h of g.hits ) {
		const key = h.target + '|' + h.html;
		if ( seen.has( key ) ) {
			continue;
		}
		seen.add( key );
		const where = [ ...new Set( g.hits.filter( ( x ) => x.target + '|' + x.html === key ).map( ( x ) => `${ x.screen } (${ x.view })` ) ) ];
		md += `- \`${ h.target }\` on ${ where.slice( 0, 6 ).join( ', ' ) }${ where.length > 6 ? ` and ${ where.length - 6 } more` : '' }\n  \`${ h.html.replace( /`/g, "'" ) }\`\n`;
	}
}
if ( problems.length ) {
	md += `\n## Script and console errors\n${ problems.map( ( p ) => '- ' + p ).join( '\n' ) }\n`;
}
writeFileSync( `${ OUT }/a11y.json`, JSON.stringify( { base: BASE, tags: TAGS, axe: AXE_VERSION, results }, null, '\t' ) );
writeFileSync( `${ OUT }/a11y.md`, md );
console.log( `${ screens.length } screens, ${ results.length } scans; rules violated: ${ sorted.length } (${ blocking.length } serious or critical)` );
for ( const g of sorted ) {
	console.log( `  ${ g.impact.padEnd( 8 ) } ${ g.id } (${ g.hits.length } elements)` );
}
console.log( `report: ${ OUT }/a11y.md` );
process.exit( blocking.length ? 1 : 0 );
