import assert from "node:assert/strict";
import test from "node:test";
import {
  buildRecentCustomerActivity,
  filterCustomers,
  formatCustomerDate,
  getCustomerDisplayName,
  getCustomerInitials,
  summarizeCustomers,
  type CustomerRecord,
} from "./customer-management";

const SAMPLE_CUSTOMERS: CustomerRecord[] = [
  {
    user_id: "u-pending-1",
    email: "nadia@example.com",
    full_name: "Nadia Putri",
    registered_at: "2026-12-03T08:15:00.000Z",
    approval_status: "pending",
    decided_at: null,
  },
  {
    user_id: "u-approved-1",
    email: "bintang@example.com",
    full_name: "Bintang Pratama",
    registered_at: "2026-11-28T10:00:00.000Z",
    approval_status: "approved",
    decided_at: "2026-12-02T14:30:00.000Z",
  },
  {
    user_id: "u-rejected-1",
    email: "anonim@example.com",
    full_name: "",
    registered_at: "2026-11-25T09:00:00.000Z",
    approval_status: "rejected",
    decided_at: "2026-11-26T11:00:00.000Z",
  },
  {
    user_id: "u-approved-2",
    email: "citra@example.com",
    full_name: "Citra Lestari",
    registered_at: "2026-11-20T07:00:00.000Z",
    approval_status: "approved",
    decided_at: "2026-11-20T09:00:00.000Z",
  },
];

test("summarizeCustomers counts total, pending, active, and rejected users accurately", () => {
  const summary = summarizeCustomers(SAMPLE_CUSTOMERS);
  assert.deepEqual(summary, {
    total: 4,
    pending: 1,
    active: 2,
    rejected: 1,
  });

  assert.deepEqual(summarizeCustomers([]), {
    total: 0,
    pending: 0,
    active: 0,
    rejected: 0,
  });
});

test("filterCustomers filters by search query across name, email, and id and respects status filter", () => {
  assert.equal(filterCustomers(SAMPLE_CUSTOMERS, "", "all").length, 4);
  assert.equal(filterCustomers(SAMPLE_CUSTOMERS, "bintang", "all").length, 1);
  assert.equal(filterCustomers(SAMPLE_CUSTOMERS, "NADIA@EXAMPLE.COM", "pending").length, 1);
  assert.equal(filterCustomers(SAMPLE_CUSTOMERS, "nadia", "approved").length, 0);
  assert.equal(filterCustomers(SAMPLE_CUSTOMERS, "u-rejected-1", "rejected").length, 1);
});

test("buildRecentCustomerActivity sorts by latest registration or decision and respects limit", () => {
  const recent = buildRecentCustomerActivity(SAMPLE_CUSTOMERS, 2);
  assert.equal(recent.length, 2);
  assert.equal(recent[0].userId, "u-pending-1");
  assert.equal(recent[0].actionLabel, "Menunggu persetujuan");
  assert.equal(recent[1].userId, "u-approved-1");
  assert.equal(recent[1].actionLabel, "Disetujui");

  assert.deepEqual(buildRecentCustomerActivity([], 2), []);
});

test("display name, initials, and date formatting handle empty/invalid inputs safely", () => {
  assert.equal(
    getCustomerDisplayName({ full_name: "", email: "bintang@example.com" }),
    "bintang"
  );
  assert.equal(getCustomerInitials("Nadia Putri"), "NP");
  assert.equal(getCustomerInitials("Bintang"), "BI");
  assert.equal(formatCustomerDate(null, { fallback: "Belum ada" }), "Belum ada");
  assert.notEqual(formatCustomerDate("2026-12-03T08:15:00.000Z"), "Tanggal tidak tersedia");
});
