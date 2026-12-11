import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

// The database deploy must run on every push to main. With a "paths:" filter it silently skips pushes
// that reset the history (GitHub then sees no changed files), and new migrations are never applied.
describe('Deploy database & functions workflow', () => {
  const yml = readFileSync('.github/workflows/supabase-deploy.yml', 'utf8');
  const triggers = yml.slice(yml.indexOf('\non:'), yml.indexOf('\npermissions:'));
  it('runs on every push to main, and manually', () => {
    expect(triggers).toMatch(/push:\s*\n\s*branches:\s*\[main\]/);
    expect(triggers).toContain('workflow_dispatch');
  });
  it('has no path filter on the push trigger', () => {
    expect(triggers).not.toMatch(/^\s*paths(-ignore)?:/m);
  });
  it('applies migrations before deploying the function that depends on them', () => {
    expect(yml.indexOf('supabase db push')).toBeGreaterThan(-1);
    expect(yml.indexOf('supabase functions deploy')).toBeGreaterThan(yml.indexOf('supabase db push'));
  });
});
