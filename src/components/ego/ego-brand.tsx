import { useEffect, useId, useRef, useState } from "react";
import { EgoRobo3D } from "./ego-robo-3d";

interface EgoBrandProps {
  size?: "sm" | "md" | "lg";
  showSubtitle?: boolean;
  variant?: "auto" | "navy";
  className?: string;
}

export function EgoLogoMark({
  size = "md",
  className = "",
}: {
  size?: "sm" | "md" | "lg";
  className?: string;
}) {
  const gradId = useId();
  const dim =
    size === "sm"
      ? "h-8 w-8 rounded-xl"
      : size === "lg"
        ? "h-12 w-12 rounded-2xl"
        : "h-9 w-9 rounded-xl";

  return (
    <div
      className={`relative shrink-0 overflow-hidden bg-[#101827] ring-1 ring-[#D4AF37]/45 shadow-xs ${dim} ${className}`}
    >
      <svg
        viewBox="0 0 64 64"
        className="h-full w-full"
        role="img"
        aria-label="Logo EGO Personal AI"
      >
        <defs>
          <linearGradient id={gradId} x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#F5DE93" />
            <stop offset="52%" stopColor="#D4AF37" />
            <stop offset="100%" stopColor="#A9821E" />
          </linearGradient>
        </defs>
        <rect width="64" height="64" rx="16" fill="#101827" />
        <rect
          x="5.5"
          y="5.5"
          width="53"
          height="53"
          rx="12"
          fill="none"
          stroke="rgba(212, 175, 55, 0.22)"
          strokeWidth="1.25"
        />
        <path
          d="M17 18.5H45L41.5 24H17V18.5ZM17 29.5H38.5L35 35H17V29.5ZM17 40.5H45L41.5 46H17V40.5Z"
          fill={`url(#${gradId})`}
        />
        <polygon points="46.5,28 50.5,32 46.5,36 42.5,32" fill="#FF4DDE" fillOpacity="0.92" />
      </svg>
    </div>
  );
}

/**
 * Luxury-Futuristic Robo AI Avatar:
 * Midnight Navy precision titanium chassis, Champagne Gold chamfered crest & telemetry nodes,
 * and expressive dark-glass AI visor optics reactive to state (idle / thinking / happy / alert).
 */
/**
 * Robo EGO signature character — a compact guardian/companion silhouette.
 * The faceted crown, split side fins, glass visor and chest core form a
 * recognisable identity at both mobile-icon and hero sizes.
 */
export function EgoRoboAvatar({
  size = "md",
  mode = "idle",
  className = "",
}: {
  size?: "sm" | "md" | "lg";
  mode?: "idle" | "processing" | "thinking" | "happy" | "alert";
  className?: string;
}) {
  const goldId = useId();
  const shellId = useId();
  const glowId = useId();
  const expressionColor =
    mode === "happy" ? "#14B8A6" : mode === "alert" ? "#EF4444" : "#FF4DDE";
  const dim =
    size === "sm" ? "h-8 w-8" : size === "lg" ? "h-14 w-14" : "h-10 w-10";

  return (
    <svg viewBox="0 0 64 64" className={`${dim} ${className}`} aria-hidden="true" focusable="false">
      <defs>
        <linearGradient id={goldId} x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#F7E7AD" />
          <stop offset="48%" stopColor="#D4AF37" />
          <stop offset="100%" stopColor="#92701C" />
        </linearGradient>
        <linearGradient id={shellId} x1="0" y1="0" x2="0.9" y2="1">
          <stop offset="0%" stopColor="#263753" />
          <stop offset="48%" stopColor="#142137" />
          <stop offset="100%" stopColor="#080F1C" />
        </linearGradient>
        <radialGradient id={glowId} cx="50%" cy="45%" r="60%">
          <stop offset="0%" stopColor={expressionColor} stopOpacity="0.32" />
          <stop offset="100%" stopColor={expressionColor} stopOpacity="0" />
        </radialGradient>
      </defs>

      {/* Signature split crest and crown beacon */}
      <path d="M29 9.5 32 4l3 5.5" fill="none" stroke={`url(#${goldId})`} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
      <circle className="ego-robo-antenna" cx="32" cy="4.5" r="2.2" fill={expressionColor} />
      <path d="M18 17 23 10.5 32 8l9 2.5L46 17l-5.5 2.2H23.5L18 17Z" fill={`url(#${goldId})`} />
      <path d="m27 14 5-3 5 3-5 4-5-4Z" fill="#101827" />
      <path d="m31 13 1-1 1 1-1 2-1-2Z" fill="#FF4DDE" />

      {/* Compact armored shoulders and chest core */}
      <path d="M13 48.5c1.4-5.1 6.1-8.2 12.1-9.2h13.8c6 1 10.7 4.1 12.1 9.2l2.1 8H10.9l2.1-8Z" fill={`url(#${shellId})`} stroke={`url(#${goldId})`} strokeWidth="1.5" />
      <path d="M23 43.5 32 48l9-4.5 3.2 4.1-3.4 8H23.2l-3.4-8 3.2-4.1Z" fill="#101827" stroke="rgba(212,175,55,.48)" strokeWidth="1" />
      <path d="m32 47 4.1 4.1-4.1 4.1-4.1-4.1L32 47Z" fill={`url(#${goldId})`} />
      <circle cx="32" cy="51.1" r="1.35" fill="#FF4DDE" />

      {/* Swept side fins create a recognisable outer silhouette */}
      <path d="M13.5 25.5 7 22.5l1.8 14.2 5.5 3.1 2.4-5.1-3.2-9.2Z" fill={`url(#${goldId})`} />
      <path d="M50.5 25.5 57 22.5l-1.8 14.2-5.5 3.1-2.4-5.1 3.2-9.2Z" fill={`url(#${goldId})`} />
      <path d="m10.2 27.2 3.2 2.1 1.1 4.2-3.2-1.8-1.1-4.5ZM53.8 27.2l-3.2 2.1-1.1 4.2 3.2-1.8 1.1-4.5Z" fill="#101827" opacity=".72" />

      {/* Faceted helmet shell and inset bevel */}
      <path d="M15 24.5c0-7 5.4-11.5 12.1-12.6h9.8C43.6 13 49 17.5 49 24.5v12.1c0 6.5-5.5 10.2-12 11.1H27c-6.5-.9-12-4.6-12-11.1V24.5Z" fill={`url(#${shellId})`} stroke={`url(#${goldId})`} strokeWidth="1.8" />
      <path d="M19 24.5c0-5.2 4.3-8.6 9.2-9.4h7.6c4.9.8 9.2 4.2 9.2 9.4v10.7c0 5.2-4.3 8.1-9.4 8.8h-7.2c-5.1-.7-9.4-3.6-9.4-8.8V24.5Z" fill="none" stroke="rgba(255,255,255,.11)" strokeWidth="1" />

      {/* Wide dark-glass visor */}
      <path d="M19 25.2c0-2.4 1.9-4.2 4.3-4.2h17.4c2.4 0 4.3 1.8 4.3 4.2v8.1c0 2.4-1.9 4.2-4.3 4.2H23.3c-2.4 0-4.3-1.8-4.3-4.2v-8.1Z" fill="#060B14" stroke="rgba(212,175,55,.56)" strokeWidth="1.1" />
      <path d="M21.5 24.5c3.5-1.5 7-2.1 10.5-2.1s7 .6 10.5 2.1" fill="none" stroke="rgba(255,255,255,.13)" strokeWidth="1" strokeLinecap="round" />
      <ellipse cx="32" cy="30" rx="15" ry="9" fill={`url(#${glowId})`} />

      {/* State-driven expressions share one consistent eye language */}
      {mode === "happy" ? (
        <>
          <path d="M23 30.5q3-4.2 6 0M35 30.5q3-4.2 6 0" fill="none" stroke="#14B8A6" strokeWidth="2.3" strokeLinecap="round" />
          <path d="M28.5 35q3.5 2.5 7 0" fill="none" stroke="#14B8A6" strokeWidth="1.5" strokeLinecap="round" />
        </>
      ) : mode === "alert" ? (
        <>
          <path d="m23 27.5 5 5m0-5-5 5m13-5 5 5m0-5-5 5" fill="none" stroke="#EF4444" strokeWidth="2" strokeLinecap="round" />
          <path d="M28 22.5h8" stroke="#EF4444" strokeWidth="1.2" strokeLinecap="round" />
        </>
      ) : mode === "thinking" || mode === "processing" ? (
        <>
          <g className="ego-robo-eyes">
            <rect x="22.5" y="27.5" width="6" height="4.2" rx="2.1" fill="#FF4DDE" />
            <rect x="35.5" y="27.5" width="6" height="4.2" rx="2.1" fill="#FF4DDE" />
          </g>
          <circle cx="32" cy="34.5" r="1.1" fill="#D4AF37" />
        </>
      ) : (
        <g className="ego-robo-eyes">
          <rect x="22.5" y="26.5" width="6" height="8" rx="3" fill="#FF4DDE" />
          <rect x="35.5" y="26.5" width="6" height="8" rx="3" fill="#FF4DDE" />
          <circle cx="24.5" cy="28.5" r="1.1" fill="#FFFFFF" fillOpacity=".9" />
          <circle cx="37.5" cy="28.5" r="1.1" fill="#FFFFFF" fillOpacity=".9" />
        </g>
      )}

      {/* Gold jawline and neural voice indicator */}
      <path d="M25 39.5q7 3 14 0" fill="none" stroke={`url(#${goldId})`} strokeWidth="1.2" strokeLinecap="round" opacity=".8" />
      <rect className="ego-robo-voice" x="28" y="41.5" width="8" height="1.8" rx=".9" fill={expressionColor} />
    </svg>
  );
}
export function EgoAnimatedMark({
  size = "md",
  mode = "idle",
  className = "",
}: {
  size?: "sm" | "md" | "lg";
  mode?: "idle" | "active" | "locked" | "processing" | "success" | "warning";
  className?: string;
}) {
  const tone =
    mode === "success"
      ? "border-[#14B8A6]/55 shadow-sm shadow-[#14B8A6]/15"
      : mode === "warning"
        ? "border-[#EF4444]/55 shadow-sm shadow-[#EF4444]/15"
        : mode === "active" || mode === "processing"
          ? "border-[#FF4DDE]/45 shadow-sm shadow-[#FF4DDE]/15"
          : "border-[#D4AF37]/40 shadow-sm shadow-[#D4AF37]/10";

  const ringTone =
    mode === "success"
      ? "border-[#14B8A6]/30"
      : mode === "warning"
        ? "border-[#EF4444]/30"
        : mode === "active" || mode === "processing"
          ? "border-[#FF4DDE]/30"
          : "border-[#D4AF37]/25";

  const frameMotion =
    mode === "processing"
      ? ""
      : mode === "locked"
        ? "motion-safe:animate-[ego-appear_400ms_ease-out_1]"
        : mode === "active"
          ? "motion-safe:animate-[ego-pop_360ms_ease-out_1]"
          : mode === "success" || mode === "warning"
            ? "motion-safe:animate-[ego-pop_360ms_ease-out_1]"
            : "motion-safe:animate-[ego-breathe_4.2s_ease-in-out_infinite]";

  return (
    <span
      className={`relative inline-flex shrink-0 items-center justify-center rounded-[1.1rem] border bg-[#101827] p-1 ${tone} ${frameMotion} motion-reduce:animate-none ${className}`}
      aria-hidden="true"
    >
      <span
        className={`absolute inset-[-3px] rounded-[1.25rem] border ${ringTone} ${mode === "processing" ? "motion-safe:animate-[spin_2.6s_linear_infinite]" : ""} motion-reduce:animate-none`}
      />
      <EgoLogoMark size={size} className="relative z-[1]" />
    </span>
  );
}

export function EgoCompanion({
  size = "md",
  mode = "idle",
  className = "",
}: {
  size?: "sm" | "md" | "lg";
  mode?: "idle" | "processing" | "thinking" | "happy" | "alert";
  className?: string;
}) {
  const hostRef = useRef<HTMLSpanElement | null>(null);
  const [inView, setInView] = useState(true);
  const [docVisible, setDocVisible] = useState(() =>
    typeof document === "undefined" ? true : document.visibilityState === "visible"
  );

  useEffect(() => {
    const onVisChange = () => {
      setDocVisible(document.visibilityState === "visible");
    };
    document.addEventListener("visibilitychange", onVisChange);
    return () => document.removeEventListener("visibilitychange", onVisChange);
  }, []);

  useEffect(() => {
    const el = hostRef.current;
    if (!el || typeof IntersectionObserver === "undefined") return;
    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          setInView(entry.isIntersecting);
        }
      },
      { threshold: 0.05 }
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const expressionLabel = {
    idle: "EGO Robo AI siap membantu",
    processing: "EGO Robo AI sedang memproses perintah",
    thinking: "EGO Robo AI sedang menganalisis",
    happy: "EGO Robo AI menyelesaikan tugas",
    alert: "EGO Robo AI mendeteksi kondisi yang perlu diperhatikan",
  }[mode];

  return (
    <span
      ref={hostRef}
      data-paused={!inView || !docVisible ? "true" : "false"}
      data-robo-mode={mode}
      className={`ego-companion ego-companion--${size} ego-companion--${mode} ${className}`}
      role="img"
      aria-label={expressionLabel}
    >
      <span className="ego-companion__orbit" aria-hidden="true" />
      <span className="ego-companion__orbit ego-companion__orbit--inner" aria-hidden="true" />
      <span className="ego-companion__core">
        <EgoRobo3D size={size} mode={mode} />
      </span>
      <span className="ego-companion__spark" aria-hidden="true" />
    </span>
  );
}

export function EgoBrand({
  size = "md",
  showSubtitle = false,
  variant = "auto",
  className = "",
}: EgoBrandProps) {
  const titleColor =
    variant === "navy"
      ? "text-white"
      : "text-[#101827] dark:text-white";
  const aiAccentColor =
    variant === "navy"
      ? "text-[#D4AF37]"
      : "text-[#B8901F] dark:text-[#D4AF37]";
  const subtitleColor =
    variant === "navy"
      ? "text-slate-300/75"
      : "text-slate-500 dark:text-slate-300/75";

  return (
    <div className={`flex min-w-0 items-center gap-3 ${className}`}>
      <EgoAnimatedMark size={size} mode="idle" />
      <div className="min-w-0">
        <span className={`block truncate text-base font-bold tracking-tight ${titleColor}`}>
          EGO <span className={`font-semibold ${aiAccentColor}`}>Personal AI</span>
        </span>
        {showSubtitle ? (
          <span className={`block truncate text-[11px] font-medium ${subtitleColor}`}>
            Wealth &amp; Brankas Single-Owner
          </span>
        ) : null}
      </div>
    </div>
  );
}
