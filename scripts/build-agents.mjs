// Builds the Claude Code agents in agents/ from the skills in skills/, so each reviewer's instructions live in one
// place: edit the skill, then run `node scripts/build-agents.mjs`. `--check` exits 1 if agents/ is out of date.
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join( dirname( fileURLToPath( import.meta.url ) ), '..' );
const READ_ONLY = 'Read, Grep, Glob, Bash';

// Skill → the tools its agent gets.
const AGENTS = {
	'wp-org-review': READ_ONLY,
	'wp-security-audit': READ_ONLY,
	'wp-plugin-checks': READ_ONLY,
	'wp-release-critic': READ_ONLY,
	'wp-admin-ui-review': READ_ONLY + ', Write',
};

let stale = 0;
for ( const [ skill, tools ] of Object.entries( AGENTS ) ) {
	const src = readFileSync( join( ROOT, 'skills', skill, 'SKILL.md' ), 'utf8' );
	const m = src.match( /^---\n([\s\S]*?)\n---\n([\s\S]*)$/ );
	if ( ! m ) {
		throw new Error( `${ skill }: SKILL.md has no frontmatter` );
	}
	const description = ( m[ 1 ].match( /^description:\s*(.+)$/m ) || [] )[ 1 ];
	let body = m[ 2 ].replace( /^\n+/, '' );
	if ( body.includes( '<this skill>' ) ) {
		body = body.replace( /^(# .+\n)/, `$1\n> \`<this skill>\` below is the ${ skill } skill's folder: \`\${CLAUDE_PLUGIN_ROOT}/skills/${ skill }\` when this\n> repository is installed as a Claude Code plugin, otherwise \`.claude/skills/${ skill }\` in the project or\n> \`~/.claude/skills/${ skill }\`.\n` );
	}
	const out = `---\nname: ${ skill }\ndescription: ${ description }\ntools: ${ tools }\n---\n\n<!-- Built from skills/${ skill }/SKILL.md by scripts/build-agents.mjs: edit the skill, not this file. -->\n\n${ body }`;
	const file = join( ROOT, 'agents', `${ skill }.md` );
	const current = existsSync( file ) ? readFileSync( file, 'utf8' ) : '';
	if ( current !== out ) {
		stale++;
		if ( ! process.argv.includes( '--check' ) ) {
			writeFileSync( file, out );
			console.log( `built agents/${ skill }.md` );
		}
	}
}
if ( process.argv.includes( '--check' ) ) {
	console.log( stale ? `${ stale } agent(s) out of date: run node scripts/build-agents.mjs` : 'agents/ is up to date' );
	process.exit( stale ? 1 : 0 );
}
