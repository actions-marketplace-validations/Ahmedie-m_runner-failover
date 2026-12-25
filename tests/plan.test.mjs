// Runs the script inside the plan action as GitHub does, with a stand-in for the GitHub API.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

const yaml = readFileSync(new URL('../.github/actions/plan/action.yml', import.meta.url), 'utf8').replaceAll('\r', '');
const [, block] = yaml.split(/^ {8}script: \|\n/m);
const script = block.split('\n').map((line) => line.slice(10)).join('\n');
const AsyncFunction = (async () => {}).constructor;
const planScript = new AsyncFunction('core', 'context', 'getOctokit', 'process', script);

const machine = (status, ...labels) => ({ status, labels: ['self-hosted', ...labels].map((name) => ({ name })) });

async function plan(inputs, listRunners = () => assert.fail('the API must not be called without a token')) {
  const said = { outputs: {}, warnings: [], notices: [], failed: [] };
  const summary = { addRaw: () => summary, write: async () => {} };
  const core = {
    setOutput: (name, value) => { said.outputs[name] = JSON.parse(value); },
    setFailed: (message) => said.failed.push(message),
    warning: (message) => said.warnings.push(message),
    notice: (message) => said.notices.push(message),
    summary,
  };
  const getOctokit = () => ({ rest: { actions: {} }, paginate: async () => listRunners() });
  const env = { GITHUB_RUNNER: 'ubuntu-latest', MACHINES: 'Windows', FIRST: 'github', GITHUB_HOSTED: 'available', STATUS_TOKEN: '', ...inputs };
  await planScript(core, { repo: { owner: 'o', repo: 'r' } }, getOctokit, { env });
  return { ...said, first: said.outputs.first };
}

const WINDOWS = ['self-hosted', 'Windows'];
const badToken = () => { throw new Error('Bad credentials'); };

test('GitHub-hosted first, and the machine when GitHub refused', async () => {
  assert.equal((await plan({})).first, 'ubuntu-latest');
  const refused = await plan({ GITHUB_HOSTED: 'unavailable' });
  assert.deepEqual(refused.first, WINDOWS);
  assert.equal(refused.notices.length, 1);
});

test('with a token, an offline machine is skipped', async () => {
  const inputs = { FIRST: 'machines', STATUS_TOKEN: 't' };
  assert.equal((await plan(inputs, () => [machine('offline', 'Windows')])).first, 'ubuntu-latest');
  assert.deepEqual((await plan(inputs, () => [machine('online', 'Windows')])).first, WINDOWS);
  const second = await plan({ MACHINES: 'Linux\nWindows', GITHUB_HOSTED: 'unavailable', STATUS_TOKEN: 't' }, () => [machine('online', 'windows')]);
  assert.deepEqual(second.first, WINDOWS);
});

test('a token that no longer works never stops the run: a warning, and the choice made without it', async () => {
  for (const GITHUB_HOSTED of ['available', 'unavailable']) {
    const without = await plan({ GITHUB_HOSTED });
    const expired = await plan({ GITHUB_HOSTED, STATUS_TOKEN: 'expired' }, badToken);
    assert.deepEqual(expired.outputs, without.outputs);
    assert.deepEqual(expired.failed, []);
    assert.match(expired.warnings.join(), /RUNNER_STATUS_TOKEN.*Bad credentials/);
  }
});

test('every machine offline: the first one is waited for', async () => {
  const waits = await plan({ GITHUB_HOSTED: 'unavailable', STATUS_TOKEN: 't' }, () => [machine('offline', 'Windows')]);
  assert.deepEqual(waits.first, WINDOWS);
});

test('wrong inputs are refused with a message', async () => {
  assert.match((await plan({ FIRST: 'mine' })).failed.join(), /first must be github or machines/);
  assert.match((await plan({ GITHUB_RUNNER: '', MACHINES: '' })).failed.join(), /set github, machines or both/);
});

test('the workflow names the plan by commit, and that commit holds this plan', () => {
  const workflow = readFileSync(new URL('../.github/workflows/runner-failover.yml', import.meta.url), 'utf8');
  const pins = [...workflow.matchAll(/uses: \S+\/actions\/plan@(\S+)/g)].map((match) => match[1]);
  assert.equal(pins.length, 2);
  for (const pin of pins) {
    assert.match(pin, /^[0-9a-f]{40}([0-9a-f]{24})?$/);
    const pinned = execFileSync('git', ['show', `${pin}:.github/actions/plan/action.yml`], { cwd: new URL('..', import.meta.url), encoding: 'utf8' });
    assert.equal(pinned.replaceAll('\r', ''), yaml, 'push the plan first, then put its commit in runner-failover.yml');
  }
});
