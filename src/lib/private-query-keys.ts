export type AuthSessionEvent =
  | "INITIAL_SESSION"
  | "SIGNED_IN"
  | "SIGNED_OUT"
  | "TOKEN_REFRESHED"
  | "USER_UPDATED"
  | "PASSWORD_RECOVERY"
  | "MFA_CHALLENGE_VERIFIED"
  | string;

export function identityScopedQueryKey<T extends readonly unknown[]>(
  prefix: T,
  userId: string | null
): readonly [...T, string] {
  return [...prefix, userId ?? "anonymous"];
}

/**
 * Private cache must be purged when a session ends or a different identity
 * replaces the current one. Initial session discovery does not purge anything.
 */
export function shouldPurgePrivateCache(
  event: AuthSessionEvent,
  previousUserId: string | null,
  nextUserId: string | null
): boolean {
  return event === "SIGNED_OUT" || (
    previousUserId !== null && previousUserId !== nextUserId
  );
}
