export interface PageResult<T, E = unknown> {
  data: T[] | null;
  error: E | null;
}

/**
 * Read every page in a stable, caller-defined order.
 * The caller must apply deterministic ordering before range(from, to).
 */
export async function fetchAllPages<T, E = unknown>(
  fetchPage: (from: number, to: number) => PromiseLike<PageResult<T, E>>,
  pageSize = 500
): Promise<PageResult<T, E>> {
  if (!Number.isInteger(pageSize) || pageSize < 1) {
    throw new Error("Ukuran halaman harus berupa bilangan bulat positif.");
  }

  const rows: T[] = [];
  for (let offset = 0; ; offset += pageSize) {
    const page = await fetchPage(offset, offset + pageSize - 1);
    if (page.error) return { data: null, error: page.error };

    const pageRows = page.data ?? [];
    rows.push(...pageRows);
    if (pageRows.length < pageSize) {
      return { data: rows, error: null };
    }
  }
}
