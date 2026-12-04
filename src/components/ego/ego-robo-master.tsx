import { useEffect, useRef } from "react";
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

type RoboMode = "idle" | "processing" | "thinking" | "happy" | "alert" | "wink" | "curious" | "surprised" | "reading" | "greeting" | "excited" | "speaking";

const C = { navy: 0x101827, white: 0xf7f8fc, gold: 0xd4af37, magenta: 0xff4dde, glass: 0x080b18 };

function mat(color: number, metalness = 0.48, roughness = 0.3) {
  return new THREE.MeshStandardMaterial({ color, metalness, roughness });
}

/** Owner-approved Robo EGO master reconstruction. Geometry is authored here from the
 * canonical character sheet; it does not reuse the excluded PR #77/#78 artwork or code. */
function buildMaster(mode: RoboMode) {
  const root = new THREE.Group();
  const white = mat(C.white, 0.42, 0.24);
  const navy = mat(C.navy, 0.72, 0.22);
  const gold = mat(C.gold, 0.86, 0.2);
  const glass = new THREE.MeshPhysicalMaterial({ color: C.glass, metalness: 0.45, roughness: 0.08, clearcoat: 1, clearcoatRoughness: 0.04 });
  const glow = new THREE.MeshStandardMaterial({ color: C.magenta, emissive: C.magenta, emissiveIntensity: 2.2, metalness: 0.2, roughness: 0.18 });
  const add = (geometry: THREE.BufferGeometry, material: THREE.Material, parent: THREE.Group, p: [number,number,number], s?: [number,number,number], r?: [number,number,number]) => {
    const mesh = new THREE.Mesh(geometry, material);
    mesh.position.set(...p); if (s) mesh.scale.set(...s); if (r) mesh.rotation.set(...r);
    parent.add(mesh); return mesh;
  };
  const ball = (material: THREE.Material, parent: THREE.Group, p: [number,number,number], s: [number,number,number]) =>
    add(new THREE.SphereGeometry(1, 24, 18), material, parent, p, s);
  const rounded = (material: THREE.Material, parent: THREE.Group, p: [number,number,number], s: [number,number,number], radius = 0.12) =>
    add(new RoundedBoxGeometry(s[0], s[1], s[2], 4, radius), material, parent, p);

  // Compact armored body, white outer plates over a navy core.
  const torso = new THREE.Group(); torso.position.y = -0.82; root.add(torso);
  ball(navy, torso, [0,0,0], [0.57,0.67,0.38]);
  rounded(white, torso, [0,0.02,0.26], [0.88,0.94,0.22], 0.22);
  rounded(navy, torso, [0,-0.02,0.39], [0.53,0.65,0.08], 0.12);
  // Gold EGO chest insignia.
  rounded(gold, torso, [0,0.13,0.45], [0.28,0.045,0.025], 0.012);
  rounded(gold, torso, [-0.09,0.06,0.45], [0.045,0.15,0.025], 0.012);
  rounded(gold, torso, [0.08,-0.02,0.45], [0.045,0.15,0.025], 0.012);
  rounded(gold, torso, [0,-0.13,0.45], [0.22,0.04,0.025], 0.012);
  // Neck ring and shoulder armor.
  ball(gold, root, [0,-0.38,0.02], [0.25,0.16,0.24]);
  const arms: THREE.Group[] = [];
  for (const side of [-1,1]) {
    const shoulder = new THREE.Group(); shoulder.position.set(side*0.57,-0.52,0); root.add(shoulder); arms.push(shoulder);
    ball(navy, shoulder, [0,0,0], [0.27,0.28,0.27]);
    ball(white, shoulder, [side*0.02,-0.03,0.12], [0.24,0.25,0.2]);
    const upper = new THREE.Group(); upper.position.set(0,-0.22,0); shoulder.add(upper);
    rounded(navy, upper, [0,-0.18,0], [0.24,0.43,0.24], 0.1);
    ball(gold, upper, [0,-0.36,0.03], [0.14,0.13,0.14]);
    rounded(white, upper, [0,-0.52,0.02], [0.23,0.24,0.23], 0.09);
    ball(navy, upper, [0,-0.67,0.08], [0.16,0.19,0.16]);
  }
  // Hip and segmented legs with white shin guards and navy boots.
  ball(navy, root, [0,-1.48,0], [0.48,0.22,0.34]);
  for (const side of [-1,1]) {
    const leg = new THREE.Group(); leg.position.set(side*0.27,-1.58,0); root.add(leg);
    rounded(navy, leg, [0,-0.22,0], [0.32,0.48,0.32], 0.12);
    ball(gold, leg, [0,-0.43,0.02], [0.19,0.13,0.2]);
    rounded(white, leg, [0,-0.67,0.06], [0.39,0.4,0.39], 0.15);
    rounded(gold, leg, [0,-0.84,0.22], [0.38,0.09,0.16], 0.035);
    rounded(navy, leg, [0,-0.93,0.1], [0.43,0.2,0.54], 0.09);
  }
  // Rounded helmet with white shell, dark visor and gold V crest.
  const head = new THREE.Group(); head.position.set(0,0.24,0.02); root.add(head);
  ball(navy, head, [0,0,0], [0.94,0.84,0.66]);
  ball(white, head, [0,0.02,0.08], [0.87,0.77,0.62]);
  rounded(glass, head, [0,0.02,0.58], [1.36,0.68,0.18], 0.27);
  // Gold brow/crest is a V-shaped pair of tapered armor fins.
  add(new THREE.BoxGeometry(0.13,0.53,0.1), gold, head, [-0.16,0.47,0.67], [1,1,1], [0,0,-0.58]);
  add(new THREE.BoxGeometry(0.13,0.53,0.1), gold, head, [0.16,0.47,0.67], [1,1,1], [0,0,0.58]);
  rounded(gold, head, [0,0.73,0.18], [0.22,0.17,0.18], 0.06);
  // Circular illuminated side modules.
  for (const side of [-1,1]) {
    const x = side*0.88;
    add(new THREE.CylinderGeometry(0.25,0.25,0.14,32), navy, head, [x,0,0.02], undefined, [0,0,Math.PI/2]);
    add(new THREE.TorusGeometry(0.19,0.045,12,32), gold, head, [x+side*0.075,0,0.02], undefined, [0,Math.PI/2,0]);
    add(new THREE.TorusGeometry(0.135,0.035,12,32), glow, head, [x+side*0.09,0,0.02], undefined, [0,Math.PI/2,0]);
  }
  // Digital eyes: curved magenta arcs for the happy reference expression, glyphs otherwise.
  const eyeY = mode === "surprised" ? 0.04 : 0.03;
  for (const side of [-1,1]) {
    const eye = mode === "happy" || mode === "excited"
      ? new THREE.TorusGeometry(0.12,0.035,10,24,Math.PI)
      : new THREE.SphereGeometry(mode === "surprised" ? 0.105 : 0.075,16,12);
    const e = add(eye, glow, head, [side*0.29,eyeY,0.69], [1,1.2,0.35]);
    if (mode === "wink" && side === 1) e.scale.set(1.25,0.28,0.35);
    if (mode === "thinking" && side === 1) e.position.y += 0.07;
    if (mode === "alert" || mode === "surprised") e.scale.multiplyScalar(1.12);
  }
  // Rear shell detail visible in side/back rotation.
  rounded(navy, head, [0,-0.12,-0.54], [0.66,0.55,0.16], 0.13);
  rounded(gold, head, [0,-0.12,-0.64], [0.32,0.07,0.03], 0.02);

  // Pose controls: greeting raises the right arm; excited lifts both arms.
  if (mode === "greeting") arms[1].rotation.z = -1.55;
  if (mode === "excited") { arms[0].rotation.z = 1.05; arms[1].rotation.z = -1.05; }
  if (mode === "thinking" || mode === "curious") { arms[1].rotation.z = -0.45; head.rotation.z = -0.08; }
  if (mode === "reading") { arms[0].rotation.z = 0.55; arms[1].rotation.z = -0.55; }
  if (mode === "alert" || mode === "surprised") head.rotation.z = 0.035;
  return { root, glow };
}

function MiniRobo({ mode, full, half = false }: { mode: RoboMode; full: boolean; half?: boolean }) {
  const eyes = mode === "happy" || mode === "excited" ? <><path d="M27 35 Q33 25 39 35" /><path d="M53 35 Q59 25 65 35" /></> :
    mode === "wink" ? <><path d="M27 35 Q33 27 39 35" /><ellipse cx="59" cy="34" rx="3.2" ry="5" /></> :
    <><ellipse cx="33" cy="34" rx={mode === "surprised" ? 5 : 3.8} ry={mode === "surprised" ? 6 : 4.2} /><ellipse cx="59" cy="34" rx={mode === "surprised" ? 5 : 3.8} ry={mode === "surprised" ? 6 : 4.2} /></>;
  return <svg viewBox={full ? (half ? "0 0 92 112" : "0 0 92 142") : "0 0 92 88"} className="h-full w-full" aria-hidden="true">
    {full && <><path d="M30 82 L24 112 L18 128 L39 130 L45 108 L48 87 M62 82 L68 112 L74 128 L53 130 L47 108 L44 87" fill="#101827" stroke="#D4AF37" strokeWidth="3" /><path d="M21 123 L42 123 L41 136 L14 136 Z M50 123 L72 123 L78 136 L51 136 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2"/><path d="M25 81 L67 81 L72 101 L20 101 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2"/><path d="M31 87 L61 87 L59 98 L33 98 Z" fill="#101827"/><text x="46" y="96" textAnchor="middle" fontSize="5" fill="#D4AF37" fontWeight="bold">EGO</text><path d="M23 84 L13 103 L8 100 M69 84 L79 103 L84 100" fill="none" stroke="#101827" strokeWidth="8" strokeLinecap="round"/></>}
    <path d="M22 20 Q22 4 46 5 Q70 4 70 20 L75 48 Q73 68 46 70 Q19 68 17 48 Z" fill="#F7F8FC" stroke="#D4AF37" strokeWidth="2.5"/>
    <path d="M19 29 Q46 18 73 29 L70 52 Q46 66 22 52 Z" fill="#080B18" stroke="#101827" strokeWidth="2"/>
    <g fill="none" stroke="#FF4DDE" strokeWidth="3.2" strokeLinecap="round">{eyes}</g>
    <path d="M29 16 L46 1 L63 16 L52 20 L46 14 L40 20 Z" fill="#D4AF37" stroke="#F7D979" strokeWidth="1"/>
    <circle cx="16" cy="42" r="8" fill="#101827" stroke="#D4AF37" strokeWidth="2"/><circle cx="16" cy="42" r="4.5" fill="none" stroke="#FF4DDE" strokeWidth="2"/>
    <circle cx="76" cy="42" r="8" fill="#101827" stroke="#D4AF37" strokeWidth="2"/><circle cx="76" cy="42" r="4.5" fill="none" stroke="#FF4DDE" strokeWidth="2"/>
  </svg>;
}

export function EgoRobo3D({ mode = "idle", size = "md", className = "" }: { mode?: RoboMode; size?: "sm" | "md" | "lg"; className?: string }) {
  const hostRef = useRef<HTMLDivElement | null>(null);
  useEffect(() => {
    const host = hostRef.current;
    if (!host || size !== "lg") return;
    let renderer: THREE.WebGLRenderer;
    try { renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, powerPreference: "low-power" }); }
    catch { host.dataset.webgl = "unsupported"; return; }
    host.dataset.webgl = "ready";
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
    renderer.setClearColor(0x000000, 0);
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    const scene = new THREE.Scene();
    const camera = new THREE.PerspectiveCamera(28, 1, 0.1, 30);
    camera.position.set(0, -0.72, 10.2);
    scene.add(new THREE.HemisphereLight(0xe5edff, 0x101827, 2.1));
    const key = new THREE.DirectionalLight(0xffedc5, 3.1); key.position.set(-3,4,5); scene.add(key);
    const rim = new THREE.PointLight(0xff4dde, 2.0, 9); rim.position.set(3,1,3); scene.add(rim);
    const { root, glow } = buildMaster(mode); scene.add(root);
    const resize = () => { const w = Math.max(1,host.clientWidth), h = Math.max(1,host.clientHeight); renderer.setSize(w,h,false); camera.aspect=w/h; camera.updateProjectionMatrix(); };
    resize(); const ro = new ResizeObserver(resize); ro.observe(host);
    host.appendChild(renderer.domElement);
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
    let raf = 0, frame = 0, visible = true;
    const draw = () => { frame += 1; const t=frame*0.012; if (!reduced.matches) { root.rotation.y=Math.sin(t*0.45)*0.09; root.position.y=Math.sin(t)*0.035; if (mode==="greeting") root.children[3].rotation.z = -1.45 + Math.sin(t*4.5)*0.22; glow.emissiveIntensity=1.8+Math.sin(t*2)*0.35; } renderer.render(scene,camera); if (!reduced.matches && visible) raf=requestAnimationFrame(draw); };
    const observer = typeof IntersectionObserver !== "undefined" ? new IntersectionObserver(([entry])=>{ visible=Boolean(entry?.isIntersecting); cancelAnimationFrame(raf); if(visible && !reduced.matches) raf=requestAnimationFrame(draw); }) : undefined;
    observer?.observe(host);
    const onVisibility=()=>{ visible=document.visibilityState==="visible"; cancelAnimationFrame(raf); if(visible && !reduced.matches) raf=requestAnimationFrame(draw); };
    document.addEventListener("visibilitychange",onVisibility);
    const onMotion=()=>{ cancelAnimationFrame(raf); if(reduced.matches) renderer.render(scene,camera); else if(visible) raf=requestAnimationFrame(draw); };
    reduced.addEventListener?.("change",onMotion); draw();
    return ()=>{ cancelAnimationFrame(raf); document.removeEventListener("visibilitychange",onVisibility); reduced.removeEventListener?.("change",onMotion); observer?.disconnect(); ro.disconnect(); scene.traverse(o=>{ if(o instanceof THREE.Mesh){o.geometry.dispose(); const ms=Array.isArray(o.material)?o.material:[o.material]; ms.forEach(m=>m.dispose());}}); renderer.dispose(); renderer.domElement.remove(); };
  }, [mode,size]);
  const full = size !== "sm";
  const half = size === "md";
  const label = mode === "thinking" || mode === "processing" ? "Robo EGO sedang berpikir" : mode === "happy" ? "Robo EGO senang" : mode === "greeting" ? "Robo EGO menyapa" : "Robo EGO siap membantu";
  return <div ref={hostRef} className={`ego-robo-3d relative shrink-0 ${size === "sm" ? "h-8 w-8" : size === "lg" ? "h-[220px] w-[176px]" : "h-[88px] w-[72px]"} ${className}`} data-robo-mode={mode} role="img" aria-label={label}>
    <span className="pointer-events-none absolute inset-0">{size === "sm" ? <MiniRobo mode={mode} full={false}/> : <MiniRobo mode={mode} full={true} half={half}/>}</span>
  </div>;
}
