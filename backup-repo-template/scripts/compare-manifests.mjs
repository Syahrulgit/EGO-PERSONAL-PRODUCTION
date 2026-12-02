import fs from "node:fs";

function normalizeList(items, keyFn) {
  return [...(items || [])].sort((a, b) => keyFn(a).localeCompare(keyFn(b)));
}

function diffSets(sourceArr, restoredArr, keyFn, label) {
  const errors = [];
  const srcMap = new Map(normalizeList(sourceArr, keyFn).map((item) => [keyFn(item), item]));
  const dstMap = new Map(normalizeList(restoredArr, keyFn).map((item) => [keyFn(item), item]));

  for (const [key, srcItem] of srcMap.entries()) {
    if (!dstMap.has(key)) {
      errors.push(`[${label}] Hilang di hasil restore: ${key}`);
    } else if (JSON.stringify(srcItem) !== JSON.stringify(dstMap.get(key))) {
      errors.push(`[${label}] Tidak identik pada ${key}`);
    }
  }
  for (const key of dstMap.keys()) {
    if (!srcMap.has(key)) {
      errors.push(`[${label}] Ekstra tak terduga di hasil restore: ${key}`);
    }
  }
  return errors;
}

/**
 * Compares production read-only metadata manifest with restored ephemeral PG 17 manifest across:
 * 1. Structure (tables, columns, types, views)
 * 2. Constraints (PK, FK, CHECK, UNIQUE)
 * 3. Functions / RPCs
 * 4. RLS (enabled flag + policy definitions)
 * 5. Triggers
 * 6. Row counts
 *
 * @param {any} sourceManifest
 * @param {any} restoredManifest
 */
export function compareManifests(sourceManifest, restoredManifest) {
  const checks = {
    structure: { ok: false, errors: [] },
    constraints: { ok: false, errors: [] },
    functions: { ok: false, errors: [] },
    rls: { ok: false, errors: [] },
    triggers: { ok: false, errors: [] },
    rowCounts: { ok: false, errors: [] },
  };

  // 1. Structure: tables + columns + views
  checks.structure.errors.push(
    ...diffSets(
      sourceManifest.tables,
      restoredManifest.tables,
      (t) => `${t.schema}.${t.table}:${t.column}`,
      "STRUKTUR_KOLOM"
    ),
    ...diffSets(
      sourceManifest.views,
      restoredManifest.views,
      (v) => `${v.schema}.${v.view}`,
      "STRUKTUR_VIEW"
    )
  );
  checks.structure.ok = checks.structure.errors.length === 0;

  // 2. Constraints
  checks.constraints.errors.push(
    ...diffSets(
      sourceManifest.constraints,
      restoredManifest.constraints,
      (c) => `${c.schema}.${c.table}:${c.name}:${c.type}`,
      "CONSTRAINT"
    )
  );
  checks.constraints.ok = checks.constraints.errors.length === 0;

  // 3. Functions / RPCs
  checks.functions.errors.push(
    ...diffSets(
      sourceManifest.functions,
      restoredManifest.functions,
      (f) => `${f.schema}.${f.name}(${f.args})`,
      "FUNGSI_RPC"
    )
  );
  checks.functions.ok = checks.functions.errors.length === 0;

  // 4. RLS (table relrowsecurity + pg_policies)
  checks.rls.errors.push(
    ...diffSets(
      sourceManifest.rlsTables,
      restoredManifest.rlsTables,
      (r) => `${r.schema}.${r.table}`,
      "RLS_STATUS"
    ),
    ...diffSets(
      sourceManifest.rlsPolicies,
      restoredManifest.rlsPolicies,
      (p) => `${p.schema}.${p.table}:${p.policy}`,
      "RLS_POLICY"
    )
  );
  checks.rls.ok = checks.rls.errors.length === 0;

  // 5. Triggers
  checks.triggers.errors.push(
    ...diffSets(
      sourceManifest.triggers,
      restoredManifest.triggers,
      (tr) => `${tr.schema}.${tr.table}:${tr.trigger}`,
      "TRIGGER"
    )
  );
  checks.triggers.ok = checks.triggers.errors.length === 0;

  // 6. Row counts
  checks.rowCounts.errors.push(
    ...diffSets(
      sourceManifest.rowCounts,
      restoredManifest.rowCounts,
      (rc) => `${rc.schema}.${rc.table}`,
      "JUMLAH_BARIS"
    )
  );
  checks.rowCounts.ok = checks.rowCounts.errors.length === 0;

  const allErrors = Object.values(checks).flatMap((c) => c.errors);
  return {
    ok: allErrors.length === 0,
    checks,
    errors: allErrors,
  };
}

function runCli() {
  const [, , sourcePath, restoredPath] = process.argv;
  if (!sourcePath || !restoredPath) {
    console.error("Usage: node compare-manifests.mjs <source-manifest.json> <restored-manifest.json>");
    process.exit(2);
  }
  const sourceManifest = JSON.parse(fs.readFileSync(sourcePath, "utf8"));
  const restoredManifest = JSON.parse(fs.readFileSync(restoredPath, "utf8"));
  const result = compareManifests(sourceManifest, restoredManifest);

  for (const [name, detail] of Object.entries(result.checks)) {
    console.log(`VERIFY_${name.toUpperCase()}=${detail.ok ? "PASS" : "FAIL"} errors=${detail.errors.length}`);
  }

  if (!result.ok) {
    for (const err of result.errors) {
      console.error(err);
    }
    process.exit(1);
  }
  console.log("RESTORE_MANIFEST_COMPARE=PASS");
}

if (import.meta.url === `file://${process.argv[1]}`) {
  runCli();
}
