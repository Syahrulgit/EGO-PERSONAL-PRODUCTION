type RoboMode = "idle" | "processing" | "thinking" | "happy" | "alert" | "wink" | "curious" | "surprised" | "reading" | "greeting" | "excited" | "speaking";

function MiniRobo({ mode, full, half = false }: { mode: RoboMode; full: boolean; half?: boolean }) {
  const eyes = mode === "happy" || mode === "excited" ? <><path d="M27 35 Q33 25 39 35" /><path d="M53 35 Q59 25 65 35" /></> :
    mode === "wink" ? <><path d="M27 35 Q33 27 39 35" /><ellipse cx="59" cy="34" rx="3.2" ry="5" /></> :
    <><ellipse cx="33" cy="34" rx={mode === "surprised" ? 5 : 3.8} ry={mode === "surprised" ? 6 : 4.2} /><ellipse cx="59" cy="34" rx={mode === "surprised" ? 5 : 3.8} ry={mode === "surprised" ? 6 : 4.2} /></>;
  return <svg viewBox={full ? (half ? "0 0 92 112" : "0 0 92 142") : "0 0 92 88"} className="h-full w-full" aria-hidden="true">
    {full && <><path d="M30 82 L24 112 L18 128 L39 130 L45 108 L48 87 M62 82 L68 112 L74 128 L53 130 L47 108 L44 87" fill="#101827" stroke="#D4AF37" strokeWidth="3" /><path d="M21 123 L42 123 L41 136 L14 136 Z M50 123 L72 123 L78 136 L51 136 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2"/><path d="M25 81 L67 81 L72 101 L20 101 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2"/><path d="M31 87 L61 87 L59 98 L33 98 Z" fill="#101827"/><text x="46" y="96" textAnchor="middle" fontSize="5" fill="#D4AF37" fontWeight="bold">EGO</text><path d="M23 84 L13 103 L8 100" fill="none" stroke="#101827" strokeWidth="8" strokeLinecap="round"/><g className={mode === "greeting" ? "ego-robo-arm-wave" : undefined}><path d="M69 84 L79 103 L84 100" fill="none" stroke="#101827" strokeWidth="8" strokeLinecap="round"/></g></>}
    <path d="M22 20 Q22 4 46 5 Q70 4 70 20 L75 48 Q73 68 46 70 Q19 68 17 48 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2.5"/>
    <path d="M19 29 Q46 18 73 29 L70 52 Q46 66 22 52 Z" fill="#080B18" stroke="#101827" strokeWidth="2"/>
    <g fill="none" stroke="#FF4DDE" strokeWidth="3.2" strokeLinecap="round">{eyes}</g>
    <path d="M29 16 L46 1 L63 16 L52 20 L46 14 L40 20 Z" fill="#D4AF37" stroke="#F7D979" strokeWidth="1"/>
    <circle cx="16" cy="42" r="8" fill="#101827" stroke="#D4AF37" strokeWidth="2"/><circle cx="16" cy="42" r="4.5" fill="none" stroke="#FF4DDE" strokeWidth="2"/>
    <circle cx="76" cy="42" r="8" fill="#101827" stroke="#D4AF37" strokeWidth="2"/><circle cx="76" cy="42" r="4.5" fill="none" stroke="#FF4DDE" strokeWidth="2"/>
  </svg>;
}

export function EgoRobo3D({ mode = "idle", size = "md", className = "" }: { mode?: RoboMode; size?: "sm" | "md" | "lg"; className?: string }) {
  const full = size !== "sm";
  const half = size === "md";
  const label = mode === "thinking" || mode === "processing" ? "Robo EGO sedang berpikir" : mode === "happy" ? "Robo EGO senang" : mode === "greeting" ? "Robo EGO menyapa" : "Robo EGO siap membantu";
  return (
    <div
      className={`ego-robo-3d relative shrink-0 ${size === "sm" ? "h-8 w-8" : size === "lg" ? "h-[220px] w-[176px]" : "h-[88px] w-[72px]"} ${className}`}
      data-robo-mode={mode}
      role="img"
      aria-label={label}
    >
      <MiniRobo mode={mode} full={full} half={half} />
    </div>
  );
}
