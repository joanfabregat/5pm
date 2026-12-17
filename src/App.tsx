import { useState } from 'react';
import { CountdownClock } from './components/CountdownClock';
import { Settings } from './components/Settings';
import { loadTargetHour, loadTargetMinute, saveTarget } from './lib/storage';

function App() {
  const [targetHour, setTargetHour] = useState(loadTargetHour);
  const [targetMinute, setTargetMinute] = useState(loadTargetMinute);
  const [showSettings, setShowSettings] = useState(false);

  const handleSettingsSave = (hour: number, minute: number) => {
    setTargetHour(hour);
    setTargetMinute(minute);
    saveTarget(hour, minute);
  };

  return (
    <div className="window-container">
      {showSettings ? (
        <Settings
          targetHour={targetHour}
          targetMinute={targetMinute}
          onSave={handleSettingsSave}
          onClose={() => setShowSettings(false)}
        />
      ) : (
        <div className="flex flex-col h-full">
          <CountdownClock targetHour={targetHour} targetMinute={targetMinute} />
          <button
            onClick={() => setShowSettings(true)}
            className="absolute bottom-3 right-3 p-2 rounded-lg
                       text-zinc-500 hover:text-zinc-700 dark:text-zinc-400 dark:hover:text-zinc-200
                       hover:bg-zinc-100 dark:hover:bg-zinc-800
                       transition-colors"
            title="Settings"
          >
            <svg
              xmlns="http://www.w3.org/2000/svg"
              width="20"
              height="20"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z" />
              <circle cx="12" cy="12" r="3" />
            </svg>
          </button>
        </div>
      )}
    </div>
  );
}

export default App;
