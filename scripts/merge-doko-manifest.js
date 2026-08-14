#!/usr/bin/env node
// 把 vendored 的 doko manifest 幂等合并进指定 QwenPaw skill_pool 的 skill.json
// 用法: node merge-doko-manifest.js <pool_dir>
// QwenPaw 通过 skill_pool/skill.json 的 skills 清单加载技能；
// 仅把 SKILL.md 放进子目录而没在清单里登记，agent 扫不到 → "装了跟没装一样"。

const fs = require('fs');
const path = require('path');

const pool = process.argv[2];
if (!pool) {
  console.error('usage: merge-doko-manifest.js <pool_dir>');
  process.exit(2);
}

const manifestPath = '/opt/doko-skills-vendored/manifest.json';
if (!fs.existsSync(manifestPath)) {
  console.error('[merge] no vendored manifest, skip');
  process.exit(0);
}
const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));

const skillJsonPath = path.join(pool, 'skill.json');
let data = null;
if (fs.existsSync(skillJsonPath)) {
  try {
    data = JSON.parse(fs.readFileSync(skillJsonPath, 'utf8'));
  } catch (e) {
    console.error('[merge] WARN skill.json corrupt, recreating:', e.message);
    data = null;
  }
}
if (!data || typeof data !== 'object' || !data.skills) {
  console.error('[merge] WARN no existing skill.json, creating minimal manifest with doko only');
  data = { schema_version: 'skill-pool-manifest.v1', version: 0, skills: {}, builtin_skill_names: [] };
}
if (!data.skills) data.skills = {};

let changed = 0;
for (const [k, v] of Object.entries(manifest.skills)) {
  if (JSON.stringify(data.skills[k]) !== JSON.stringify(v)) {
    data.skills[k] = v;
    changed++;
    console.log('[merge] +', k);
  }
}
// bump version 触发 agent 重新加载
data.version = Date.now();
if (!data.builtin_skill_names) data.builtin_skill_names = [];

fs.writeFileSync(skillJsonPath, JSON.stringify(data, null, 2));
console.log(`[merge] ensured ${Object.keys(manifest.skills).length} doko entries (${changed} changed) in ${skillJsonPath}`);
