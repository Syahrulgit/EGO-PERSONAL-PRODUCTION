import assert from "node:assert/strict";
import test from "node:test";
import { fetchAllPages } from "./paginated-fetch";

test("fetchAllPages collects every page in order", async () => {
  const values = Array.from({ length: 1_205 }, (_, index) => index);
  const requested: Array<[number, number]> = [];
  const result = await fetchAllPages(async (from, to) => {
    requested.push([from, to]);
    return { data: values.slice(from, to + 1), error: null };
  }, 500);

  assert.equal(result.error, null);
  assert.deepEqual(result.data, values);
  assert.deepEqual(requested, [[0, 499], [500, 999], [1000, 1499]]);
});

test("fetchAllPages stops and returns errors without partial data", async () => {
  const result = await fetchAllPages<number, { message: string }>(async (from) => {
    if (from === 0) return { data: [1, 2], error: null };
    return { data: null, error: { message: "permission denied" } };
  }, 2);

  assert.deepEqual(result, { data: null, error: { message: "permission denied" } });
});

test("fetchAllPages rejects invalid page sizes", async () => {
  await assert.rejects(
    () => fetchAllPages(async () => ({ data: [], error: null }), 0),
    /bilangan bulat positif/
  );
});
