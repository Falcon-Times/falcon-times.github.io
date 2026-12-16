import { useState } from 'preact/hooks';
import type { ComponentChildren } from 'preact';
import { Icon } from '@/ui/Icon';

/**
 * A password box with a "Show password" button, so nobody has to type a long temporary password
 * blind. It starts hidden every time, and is hidden again as soon as the screen changes.
 */
export function PasswordField({ id, label, value, onChange, autocomplete, hint, describedBy, required = true }: {
  id: string; label: string; value: string; onChange: (v: string) => void;
  autocomplete: 'current-password' | 'new-password'; hint?: ComponentChildren; describedBy?: string; required?: boolean;
}) {
  const [shown, setShown] = useState(false);
  return (
    <div class="field">
      <label class="label" for={id}>{label}</label>
      <div class="pw-wrap">
        <input class="input" id={id} type={shown ? 'text' : 'password'} autocomplete={autocomplete} required={required} value={value}
          autocapitalize="off" autocorrect="off" spellcheck={false} aria-describedby={describedBy}
          onInput={(e) => onChange((e.target as HTMLInputElement).value)} />
        <button type="button" class="pw-toggle" aria-pressed={shown} onClick={() => setShown((s) => !s)}>
          <Icon name={shown ? 'eye-off' : 'eye'} size={18} />
          <span class="sr-only">{shown ? 'Hide password' : 'Show password'}</span>
        </button>
      </div>
      {hint && <span class="hint">{hint}</span>}
    </div>
  );
}
