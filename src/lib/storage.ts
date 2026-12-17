const DEFAULT_HOUR = 17;
const DEFAULT_MINUTE = 0;

// Browsers can refuse access to localStorage. The timer then works with the defaults.
function load(key: string, defaultValue: number): number {
  try {
    const stored = localStorage.getItem(key);
    return stored ? parseInt(stored, 10) : defaultValue;
  } catch {
    return defaultValue;
  }
}

export const loadTargetHour = () => load('targetHour', DEFAULT_HOUR);
export const loadTargetMinute = () => load('targetMinute', DEFAULT_MINUTE);

export function saveTarget(hour: number, minute: number): void {
  try {
    localStorage.setItem('targetHour', hour.toString());
    localStorage.setItem('targetMinute', minute.toString());
  } catch {
    // The target still applies until the page is closed.
  }
}
