// Collects tablet-pen strokes and exports a white PNG sample.
import { useEffect, useRef, useState } from "react";
import { paragraph } from "../sample.js";

export default function Drawing({ onUse, onClose }) {
  const canvas = useRef(null);
  const strokes = useRef([]);
  const active = useRef(null);
  const [count, setCount] = useState(0);
  const [hint, setHint] = useState("");
  const [saving, setSaving] = useState(false);

  function repaint() {
    const context = canvas.current.getContext("2d");
    context.fillStyle = "#fff";
    context.fillRect(0, 0, 1600, 1132);
    context.strokeStyle = "#111";
    context.fillStyle = "#111";
    context.lineWidth = 8;
    context.lineCap = "round";
    context.lineJoin = "round";
    for (const stroke of strokes.current) {
      context.beginPath();
      context.moveTo(...stroke[0]);
      for (const point of stroke.slice(1)) context.lineTo(...point);
      if (stroke.length === 1) {
        context.arc(...stroke[0], 4, 0, Math.PI * 2);
        context.fill();
      } else context.stroke();
    }
    setCount(strokes.current.length);
  }
  useEffect(() => {
    repaint();
  }, []);

  function point(event) {
    const box = canvas.current.getBoundingClientRect();
    return [
      ((event.clientX - box.left) / box.width) * 1600,
      ((event.clientY - box.top) / box.height) * 1132,
    ];
  }
  function finish(event) {
    if (active.current === event.pointerId) active.current = null;
  }
  return (
    <section className="panel">
      <div className="section-head">
        <h2>Draw handwriting sample</h2>
        <button className="quiet" onClick={onClose} disabled={saving}>
          Back
        </button>
      </div>
      <p className="notice">
        Use the tablet pen only. Copy the Hebrew paragraph exactly as shown,
        then choose Use sample.
      </p>
      <p className="paragraph" lang="he" dir="rtl">
        {paragraph}
      </p>
      <canvas
        ref={canvas}
        width="1600"
        height="1132"
        aria-label="Handwriting canvas. Use a tablet pen."
        onPointerDown={(event) => {
          if (saving || active.current !== null) return;
          if (event.pointerType !== "pen") {
            setHint(
              "Use an Apple Pencil or another tablet pen, or upload a photo of your handwriting.",
            );
            return;
          }
          event.preventDefault();
          canvas.current.setPointerCapture(event.pointerId);
          active.current = event.pointerId;
          strokes.current.push([point(event)]);
          repaint();
        }}
        onPointerMove={(event) => {
          if (active.current !== event.pointerId) return;
          event.preventDefault();
          strokes.current.at(-1).push(point(event));
          repaint();
        }}
        onPointerUp={finish}
        onPointerCancel={finish}
        onLostPointerCapture={finish}
      />
      {hint && <p role="status">{hint}</p>}
      <div className="actions">
        <button
          className="secondary"
          disabled={!count || saving}
          onClick={() => {
            strokes.current.pop();
            repaint();
          }}
        >
          Undo
        </button>
        <button
          className="secondary"
          disabled={!count || saving}
          onClick={() => {
            strokes.current = [];
            repaint();
          }}
        >
          Clear
        </button>
        <button
          disabled={!count || saving}
          onClick={() => {
            setSaving(true);
            canvas.current.toBlob((blob) => {
              setSaving(false);
              if (blob)
                onUse(
                  new File([blob], "handwriting.png", { type: "image/png" }),
                );
              else setHint("Could not export the drawing. Please try again.");
            }, "image/png");
          }}
        >
          {saving ? "Saving…" : "Use sample"}
        </button>
      </div>
    </section>
  );
}
