import { useEffect, useRef } from "react";
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

type RoboMode = "idle" | "processing" | "thinking" | "happy" | "alert";

// Keep only one live WebGL renderer per page; compact Robo placements use CSS fallback.
let active3DRenderer = false;

const COLORS = {
  navy: 0x101827,
  shell: 0x1b2a42,
  gold: 0xd4af37,
  magenta: 0xff4dde,
  emerald: 0x14b8a6,
  coral: 0xef4444,
};

function material(color: number, metalness = 0.72, roughness = 0.28) {
  return new THREE.MeshStandardMaterial({
    color,
    metalness,
    roughness,
    emissive: color,
    emissiveIntensity: 0.035,
  });
}

/**
 * Lightweight procedural 3D Robo EGO. Geometry is generated locally:
 * no remote model, texture download, account, or paid rendering service.
 */
export function EgoRobo3D({
  mode = "idle",
  size = "md",
  className = "",
}: {
  mode?: RoboMode;
  size?: "sm" | "md" | "lg";
  className?: string;
}) {
  const hostRef = useRef<HTMLDivElement | null>(null);
  const sizeClass = size === "sm" ? "h-9 w-9" : size === "lg" ? "h-16 w-16" : "h-12 w-12";

  useEffect(() => {
    const host = hostRef.current;
    if (!host) return;

    // Small and medium placements are intentionally lightweight. The hero-sized
    // Robo keeps the single WebGL slot; all other placements retain the same identity
    // through the CSS fallback, avoiding multiple GPU contexts on mobile browsers.
    if (size !== "lg") {
      host.dataset.webgl = "compact";
      return;
    }
    if (active3DRenderer) {
      host.dataset.webgl = "busy";
      return;
    }

    let renderer: THREE.WebGLRenderer;
    try {
      renderer = new THREE.WebGLRenderer({
        alpha: true,
        antialias: false,
        powerPreference: "low-power",
      });
    } catch {
      host.dataset.webgl = "unsupported";
      return;
    }

    active3DRenderer = true;
    host.dataset.webgl = "ready";
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
    renderer.setClearColor(0x000000, 0);
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.25;
    renderer.domElement.setAttribute("aria-hidden", "true");
    renderer.domElement.style.display = "block";
    renderer.domElement.style.width = "100%";
    renderer.domElement.style.height = "100%";
    host.appendChild(renderer.domElement);

    const scene = new THREE.Scene();
    const camera = new THREE.PerspectiveCamera(32, 1, 0.1, 30);
    camera.position.set(0, 0.12, 5.6);

    scene.add(new THREE.HemisphereLight(0xcbdcff, 0x101827, 2.0));
    const keyLight = new THREE.DirectionalLight(0xffedc2, 3.2);
    keyLight.position.set(-3, 4, 5);
    scene.add(keyLight);
    const rimLight = new THREE.PointLight(0xff4dde, 1.7, 8);
    rimLight.position.set(3, 1.5, 2.5);
    scene.add(rimLight);
    const fillLight = new THREE.PointLight(0x3d8cff, 1.3, 8);
    fillLight.position.set(-3, -1.5, 2);
    scene.add(fillLight);

    const robo = new THREE.Group();
    scene.add(robo);

    const shell = material(COLORS.shell, 0.82, 0.24);
    const dark = new THREE.MeshStandardMaterial({
      color: 0x050a13,
      metalness: 0.48,
      roughness: 0.16,
    });
    const gold = material(COLORS.gold, 0.9, 0.2);
    const accentColor =
      mode === "happy" ? COLORS.emerald : mode === "alert" ? COLORS.coral : COLORS.magenta;
    const accent = new THREE.MeshStandardMaterial({
      color: accentColor,
      emissive: accentColor,
      emissiveIntensity: mode === "alert" ? 1.35 : 0.95,
      metalness: 0.35,
      roughness: 0.22,
    });

    const addMesh = (
      geometry: THREE.BufferGeometry,
      mat: THREE.Material,
      position: [number, number, number],
      scale?: [number, number, number],
      rotation?: [number, number, number],
    ) => {
      const mesh = new THREE.Mesh(geometry, mat);
      mesh.position.set(...position);
      if (scale) mesh.scale.set(...scale);
      if (rotation) mesh.rotation.set(...rotation);
      robo.add(mesh);
      return mesh;
    };

    // Shoulder / chest silhouette.
    addMesh(new THREE.SphereGeometry(0.76, 20, 14), shell, [0, -0.82, -0.02], [1.18, 0.55, 0.62]);
    addMesh(new RoundedBoxGeometry(0.48, 0.38, 0.16, 3, 0.08), dark, [0, -0.88, 0.43]);
    addMesh(new THREE.OctahedronGeometry(0.16, 1), gold, [0, -0.88, 0.56]);
    addMesh(new THREE.SphereGeometry(0.055, 12, 10), accent, [0, -0.88, 0.69]);

    // Distinctive split gold side fins.
    addMesh(new RoundedBoxGeometry(0.2, 0.76, 0.2, 2, 0.06), gold, [-0.92, 0.1, 0], [0.72, 1, 0.75], [0, 0, -0.22]);
    addMesh(new RoundedBoxGeometry(0.2, 0.76, 0.2, 2, 0.06), gold, [0.92, 0.1, 0], [0.72, 1, 0.75], [0, 0, 0.22]);

    // Rounded faceted helmet and inset dark-glass visor.
    addMesh(new RoundedBoxGeometry(1.62, 1.48, 1.08, 4, 0.22), shell, [0, 0.22, 0.08]);
    addMesh(new RoundedBoxGeometry(1.25, 0.56, 0.16, 4, 0.13), dark, [0, 0.22, 0.62]);
    addMesh(new RoundedBoxGeometry(0.5, 0.035, 0.025, 2, 0.015), gold, [0, 0.61, 0.72]);

    // Expressive optical eyes.
    const eyeGeometry =
      mode === "happy"
        ? new THREE.TorusGeometry(0.105, 0.035, 8, 18, Math.PI)
        : new THREE.SphereGeometry(mode === "alert" ? 0.095 : 0.085, 16, 12);
    const leftEye = addMesh(eyeGeometry, accent, [-0.3, 0.2, 0.735], [1, mode === "thinking" ? 0.62 : 1, 0.38]);
    const rightEye = addMesh(eyeGeometry.clone(), accent, [0.3, 0.2, 0.735], [1, mode === "thinking" ? 0.62 : 1, 0.38]);
    if (mode === "alert") {
      leftEye.rotation.z = Math.PI / 4;
      rightEye.rotation.z = -Math.PI / 4;
    }

    // Crown crest and pulsing beacon.
    addMesh(new THREE.ConeGeometry(0.22, 0.34, 5), gold, [0, 1.02, 0.08], [1, 0.8, 0.7]);
    addMesh(new THREE.SphereGeometry(0.075, 14, 10), accent, [0, 1.22, 0.1]);

    const resize = () => {
      const width = Math.max(1, host.clientWidth);
      const height = Math.max(1, host.clientHeight);
      renderer.setSize(width, height, false);
      camera.aspect = width / height;
      camera.updateProjectionMatrix();
    };
    resize();
    const observer = new ResizeObserver(resize);
    observer.observe(host);

    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
    let frame = 0;
    let raf = 0;
    let isIntersecting = true;
    let isActive = document.visibilityState === "visible";
    const render = () => {
      frame += 1;
      const t = frame * 0.012;
      if (!reduceMotion.matches) {
        robo.rotation.y = Math.sin(t * (mode === "thinking" ? 1.8 : 0.65)) * (mode === "thinking" ? 0.13 : 0.055);
        robo.rotation.x = Math.sin(t * 0.7) * 0.025;
        robo.position.y = mode === "processing" ? Math.sin(t * 2.2) * 0.035 : Math.sin(t) * 0.018;
        rimLight.intensity = mode === "alert" ? 2.2 : 1.35 + Math.sin(t * 1.7) * 0.25;
      }
      renderer.render(scene, camera);
      if (!reduceMotion.matches && isActive) raf = window.requestAnimationFrame(render);
    };
    render();

    const syncActivity = () => {
      isActive = isIntersecting && document.visibilityState === "visible" && host.isConnected;
      window.cancelAnimationFrame(raf);
      if (isActive && !reduceMotion.matches) raf = window.requestAnimationFrame(render);
    };
    const visibilityObserver =
      typeof IntersectionObserver !== "undefined"
        ? new IntersectionObserver((entries) => {
            isIntersecting = Boolean(entries[0]?.isIntersecting);
            isActive = isIntersecting && document.visibilityState === "visible";
            window.cancelAnimationFrame(raf);
            if (isActive && !reduceMotion.matches) raf = window.requestAnimationFrame(render);
          }, { threshold: 0.01 })
        : undefined;
    visibilityObserver?.observe(host);
    document.addEventListener("visibilitychange", syncActivity);

    const onMotionChange = () => {
      window.cancelAnimationFrame(raf);
      if (reduceMotion.matches) {
        renderer.render(scene, camera);
      } else if (isActive) {
        raf = window.requestAnimationFrame(render);
      }
    };
    reduceMotion.addEventListener?.("change", onMotionChange);

    return () => {
      window.cancelAnimationFrame(raf);
      document.removeEventListener("visibilitychange", syncActivity);
      visibilityObserver?.disconnect();
      reduceMotion.removeEventListener?.("change", onMotionChange);
      observer.disconnect();
      scene.traverse((object) => {
        if (object instanceof THREE.Mesh) {
          object.geometry.dispose();
          const materials = Array.isArray(object.material) ? object.material : [object.material];
          materials.forEach((entry) => entry.dispose());
        }
      });
      renderer.dispose();
      renderer.domElement.remove();
      active3DRenderer = false;
    };
  }, [mode, size]);

  return (
    <div
      ref={hostRef}
      className={`ego-robo-3d relative shrink-0 ${sizeClass} ${className}`}
      data-robo-mode={mode}
      role="img"
      aria-label={
        mode === "thinking" || mode === "processing"
          ? "Robo EGO sedang berpikir"
          : mode === "happy"
            ? "Robo EGO selesai membantu"
            : mode === "alert"
              ? "Robo EGO memberi peringatan"
              : "Robo EGO siap membantu"
      }
    >
      <span className="ego-robo-3d__fallback" aria-hidden="true">
        <span className="ego-robo-3d__fallback-head" />
        <span className="ego-robo-3d__fallback-eyes" />
      </span>
    </div>
  );
}
