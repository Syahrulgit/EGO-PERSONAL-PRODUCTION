import { useEffect, useState } from "react";
import { KeyRound, Loader2, ShieldCheck } from "lucide-react";
import { toast } from "sonner";
import { supabase } from "../../lib/supabase";

type TotpFactor = { id: string; status: string };

export function BackupRestoreMfa({ onVerified }: { onVerified: () => void }) {
  const [factor, setFactor] = useState<TotpFactor | null>(null);
  const [qrCode, setQrCode] = useState("");
  const [manualSecret, setManualSecret] = useState("");
  const [pendingFactorId, setPendingFactorId] = useState("");
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    async function loadFactors() {
      try {
        if (!supabase) return;
        const { data, error } = await supabase.auth.mfa.listFactors();
        if (error) throw error;
        if (active) {
          const verified = data.totp.find((item) => item.status === "verified");
          setFactor(verified ? { id: verified.id, status: verified.status } : null);
        }
      } catch (error) {
        if (active) toast.error(error instanceof Error ? error.message : "Status Authenticator tidak dapat dibaca.");
      } finally {
        if (active) setLoading(false);
      }
    }
    void loadFactors();
    return () => { active = false; };
  }, []);

  async function beginSetup() {
    if (!supabase) return;
    setBusy(true);
    try {
      const { data: factors, error: listError } = await supabase.auth.mfa.listFactors();
      if (listError) throw listError;
      const unverified = factors.totp.filter((item) => item.status !== "verified");
      for (const item of unverified) {
        const { error } = await supabase.auth.mfa.unenroll({ factorId: item.id });
        if (error) throw error;
      }
      const { data, error } = await supabase.auth.mfa.enroll({
        factorType: "totp",
        friendlyName: "EGO Backup Restore",
      });
      if (error) throw error;
      setPendingFactorId(data.id);
      setQrCode(data.totp.qr_code);
      setManualSecret(data.totp.secret);
      toast.success("Pindai QR dengan Google Authenticator atau aplikasi sejenis.");
    } catch (error) {
      toast.error(error instanceof Error ? error.message : "Authenticator tidak dapat disiapkan.");
    } finally {
      setBusy(false);
    }
  }

  async function verifyCode() {
    if (!supabase || !/^\d{6}$/.test(code)) {
      toast.error("Masukkan kode 6 angka dari Authenticator.");
      return;
    }
    const factorId = pendingFactorId || factor?.id;
    if (!factorId) {
      toast.error("Siapkan Authenticator terlebih dahulu.");
      return;
    }
    setBusy(true);
    try {
      const { data: challenge, error: challengeError } = await supabase.auth.mfa.challenge({ factorId });
      if (challengeError) throw challengeError;
      const { error } = await supabase.auth.mfa.verify({
        factorId,
        challengeId: challenge.id,
        code,
      });
      if (error) throw error;
      const { data: assurance, error: assuranceError } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
      if (assuranceError) throw assuranceError;
      if (assurance.currentLevel !== "aal2") {
        throw new Error("Verifikasi Authenticator belum mencapai tingkat keamanan yang diperlukan.");
      }
      setCode("");
      setQrCode("");
      setManualSecret("");
      setPendingFactorId("");
      setFactor({ id: factorId, status: "verified" });
      onVerified();
      toast.success("Kode benar. Anda dapat melanjutkan pemulihan cadangan.");
    } catch (error) {
      toast.error(error instanceof Error ? error.message : "Kode Authenticator salah atau sudah kedaluwarsa.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-3 rounded-2xl border border-[#D4AF37]/30 bg-[#D4AF37]/5 p-3.5 dark:bg-[#D4AF37]/8">
      <div className="flex items-center gap-2 text-sm font-semibold text-[#101827] dark:text-white">
        <ShieldCheck className="h-4 w-4 text-[#B8901F]" aria-hidden="true" />
        Pengaman pemulihan cadangan
      </div>
      <p className="text-xs leading-relaxed text-slate-600 dark:text-slate-300">
        Kode ini hanya diminta saat memulihkan cadangan. Transaksi harian tetap tidak memerlukannya.
      </p>
      {loading ? (
        <p className="text-xs text-slate-500">Memeriksa Authenticator…</p>
      ) : !factor && !pendingFactorId ? (
        <button type="button" onClick={beginSetup} disabled={busy}
          className="inline-flex min-h-[40px] items-center gap-2 rounded-xl border border-[#D4AF37]/50 px-3 py-2 text-xs font-semibold text-[#8A6815] disabled:opacity-60 dark:text-[#E6C768]">
          {busy ? <Loader2 className="h-4 w-4 animate-spin" /> : <KeyRound className="h-4 w-4" />}
          Aktifkan Google Authenticator
        </button>
      ) : (
        <>
          {qrCode ? (
            <div className="space-y-2 rounded-xl bg-white p-3 text-center">
              <p className="text-xs font-semibold text-slate-700">Pindai QR ini di aplikasi Authenticator</p>
              <img src={qrCode} alt="QR untuk menyiapkan Authenticator" className="mx-auto h-44 w-44" />
              <p className="break-all text-[11px] text-slate-600">Kunci manual: {manualSecret}</p>
            </div>
          ) : (
            <p className="text-xs text-emerald-700 dark:text-emerald-300">
              Authenticator sudah terpasang. Masukkan kode 6 angka untuk mengizinkan pemulihan ini.
            </p>
          )}
          <div className="flex flex-wrap gap-2">
            <input aria-label="Kode Authenticator 6 angka" inputMode="numeric" autoComplete="one-time-code"
              maxLength={6} value={code} onChange={(event) => setCode(event.target.value.replace(/\D/g, "").slice(0, 6))}
              placeholder="6 angka" className="min-h-[40px] w-32 rounded-xl border border-slate-200 bg-white px-3 text-center font-mono tracking-[0.25em] text-[#101827] dark:border-[#1E293B] dark:bg-[#0B111E] dark:text-white" />
            <button type="button" onClick={verifyCode} disabled={busy || code.length !== 6}
              className="inline-flex min-h-[40px] items-center gap-2 rounded-xl bg-[#101827] px-3 py-2 text-xs font-semibold text-white disabled:opacity-50 dark:bg-[#D4AF37] dark:text-[#101827]">
              {busy ? <Loader2 className="h-4 w-4 animate-spin" /> : <ShieldCheck className="h-4 w-4" />}
              Verifikasi
            </button>
          </div>
        </>
      )}
    </div>
  );
}
