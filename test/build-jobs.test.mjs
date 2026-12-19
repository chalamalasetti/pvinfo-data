import test from 'node:test';
import assert from 'node:assert/strict';
import {parse} from 'yaml';
import {buildWorkflow, render, MARKER, RUN_NAME} from '../scripts/build-jobs.mjs';

const job = `name: Demo
on:
  schedule:
    - cron: '1 2 * * *'
  workflow_dispatch:
  push:
    branches: [main]
  pull_request:
jobs:
  run:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/checkout@v4
        with: {repository: someone/else, path: other}
      - run: echo hi
`;

test('keeps schedule and manual triggers, drops push and pull_request', () => {
  const w = buildWorkflow('demo.yml', job);
  assert.deepEqual(Object.keys(w.on).sort(), ['schedule', 'workflow_dispatch']);
});

test('checks out the private code repository without persisted credentials and points origin here', () => {
  const steps = buildWorkflow('demo.yml', job).jobs.run.steps;
  assert.equal(steps[0].with.repository, 'chalamalasetti/PV-Info');
  assert.equal(steps[0].with['persist-credentials'], false);
  assert.match(steps[0].with.token, /PVINFO_CODE_TOKEN/);
  assert.match(steps[1].run, /remote set-url origin .*github\.repository/);
  assert.equal(steps[2].with.repository, 'someone/else', 'other checkouts are left alone');
});

test('push-only workflows are skipped', () => {
  assert.equal(buildWorkflow('x.yml', 'on: {push: {}}\njobs: {a: {runs-on: ubuntu-latest, steps: [{run: "true"}]}}'), null);
  assert.equal(buildWorkflow('data-repo-copy.yml', job), null);
});

test('CI becomes a polling check that posts commit statuses on PV-Info', () => {
  const w = buildWorkflow('ci.yml', 'on: {pull_request: {}}\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n      - run: npm test\n');
  assert.deepEqual(Object.keys(w.on).sort(), ['schedule', 'workflow_dispatch']);
  assert.equal(w.jobs.test.needs, 'plan');
  assert.equal(w.jobs.test.steps[1].with.ref, '${{ matrix.target.ref }}');
  assert.match(w.jobs.plan.steps[0].with.script, /merge_commit_sha/);
  assert.match(w.jobs.test.steps.at(-1).with.script, /createCommitStatus/);
  assert.equal(w.jobs.test.steps.at(-1).if, 'always()');
});

test('merge-conflict status waits for computed mergeability and is cleared when resolved', async () => {
  const w = buildWorkflow('ci.yml', 'on: {pull_request: {}}\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n      - run: npm test\n');
  const script = w.jobs.plan.steps[0].with.script;
  assert.match(script, /mergeable === null/);
  assert.match(script, /No conflicts with main/);
  const AsyncFunction = (async () => {}).constructor;
  assert.doesNotThrow(() => new AsyncFunction('github', 'core', script.replace(/\$\{\{[^}]+\}\}/g, '')));
});

test('curated requirements publish the newest curation commit on a poll', () => {
  const w = buildWorkflow('curated-requirements.yml', 'name: C\non: {push: {}}\njobs:\n  publish:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n');
  assert.equal(w.jobs.publish.needs, 'pick');
  assert.equal(w.jobs.publish.steps[0].with.ref, '${{ needs.pick.outputs.sha }}');
});

test('curated pick watches the source push folders, not the workflow file', () => {
  const w = buildWorkflow('curated-requirements.yml', "name: C\non: {push: {paths: ['scripts/curation/**', 'scripts/document-catalog/verification/**', '.github/workflows/curated-requirements.yml']}}\njobs:\n  publish:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n");
  const script = w.jobs.pick.steps[0].with.script;
  assert.match(script, /const paths = \["scripts\/document-catalog\/curation","scripts\/curation","scripts\/document-catalog\/verification"\];/);
  assert.doesNotMatch(script, /\.github\/workflows/);
});

test('rendered files carry the generated marker and parse', () => {
  const text = render('demo.yml', buildWorkflow('demo.yml', job));
  assert.ok(text.startsWith(MARKER));
  assert.equal(parse(text).name, 'Demo');
});

test('manual starts take a harness_run input that shows in the run name', () => {
  const w = buildWorkflow('demo.yml', job);
  assert.deepEqual(w.on.workflow_dispatch.inputs.harness_run, {description: 'Set by the PV harness when it starts this run', type: 'string', required: false, default: ''});
  assert.equal(w['run-name'], RUN_NAME);
  assert.match(RUN_NAME, /format\('\{0\} \(harness \{1\}\)', github\.workflow, inputs\.harness_run\) \|\| github\.workflow/);
  assert.deepEqual(Object.keys(w).slice(0, 2), ['name', 'run-name']);
});

test('existing inputs are kept beside harness_run', () => {
  const w = buildWorkflow('x.yml', "name: X\non:\n  schedule: [{cron: '1 2 * * *'}]\n  workflow_dispatch:\n    inputs:\n      force: {type: boolean, default: false}\nconcurrency: {group: x, cancel-in-progress: false}\njobs: {a: {runs-on: ubuntu-latest, steps: [{run: 'true'}]}}\n");
  assert.deepEqual(Object.keys(w.on.workflow_dispatch.inputs), ['force', 'harness_run']);
  assert.deepEqual(w.concurrency, {group: 'x', 'cancel-in-progress': false}, 'an existing group is not changed');
});

test('a scheduled workflow with no concurrency group gets one; a job-level group counts', () => {
  assert.deepEqual(buildWorkflow('feed-health.yml', job).concurrency, {group: 'pv-feed-health', 'cancel-in-progress': false});
  assert.equal(Object.keys(buildWorkflow('feed-health.yml', job)).at(-1), 'jobs');
  const jobLevel = buildWorkflow('b.yml', "on: {schedule: [{cron: '1 2 * * *'}], workflow_dispatch: {}}\njobs: {a: {concurrency: {group: b}, runs-on: ubuntu-latest, steps: [{run: 'true'}]}}\n");
  assert.equal(jobLevel.concurrency, undefined);
  const manual = buildWorkflow('m.yml', "on: {workflow_dispatch: {}}\njobs: {a: {runs-on: ubuntu-latest, steps: [{run: 'true'}]}}\n");
  assert.equal(manual.concurrency, undefined, 'manual-only workflows are left alone');
  assert.ok(manual.on.workflow_dispatch.inputs.harness_run);
});

test('schedule-only workflows get no input or run name', () => {
  const w = buildWorkflow('s.yml', "on: {schedule: [{cron: '1 2 * * *'}]}\nconcurrency: {group: s}\njobs: {a: {runs-on: ubuntu-latest, steps: [{run: 'true'}]}}\n");
  assert.equal(w['run-name'], undefined);
  assert.equal(w.on.workflow_dispatch, undefined);
});

test('PV-Info checks and curated requirements can be started by the harness too', () => {
  const ci = buildWorkflow('ci.yml', 'on: {pull_request: {}}\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n      - run: npm test\n');
  assert.deepEqual(Object.keys(ci.on.workflow_dispatch.inputs), ['sha', 'recheck', 'harness_run']);
  const cur = buildWorkflow('curated-requirements.yml', 'name: C\non: {push: {}}\njobs:\n  publish:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n');
  assert.deepEqual(Object.keys(cur.on.workflow_dispatch.inputs), ['ref', 'harness_run']);
  assert.equal(cur['run-name'], RUN_NAME);
});
