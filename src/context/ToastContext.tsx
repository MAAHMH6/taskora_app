import React, { createContext, useCallback, useContext, useState } from 'react';

interface ToastItem {
  id: string;
  message: string;
  tone: 'ok' | 'er' | 'info';
}

interface ToastContextValue {
  showToast: (message: string, tone?: 'ok' | 'er' | 'info') => void;
}

const ToastContext = createContext<ToastContextValue>({ showToast: () => {} });

export const ToastProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const showToast = useCallback((message: string, tone: 'ok' | 'er' | 'info' = 'info') => {
    const id = `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
    setToasts((prev) => [...prev.slice(-2), { id, message, tone }]);
    setTimeout(() => {
      setToasts((prev) => prev.filter((t) => t.id !== id));
    }, 3400);
  }, []);

  return (
    <ToastContext.Provider value={{ showToast }}>
      {children}
      {toasts.length > 0 && (
        <div
          aria-live="polite"
          style={{
            position: 'fixed',
            top: 16,
            left: '50%',
            transform: 'translateX(-50%)',
            zIndex: 100,
            display: 'flex',
            flexDirection: 'column',
            gap: 8,
            width: 'calc(100% - 32px)',
            maxWidth: 400,
            pointerEvents: 'none',
          }}
        >
          {toasts.map((t) => (
            <div
              key={t.id}
              className="toast-item"
              style={{
                background: 'var(--s2)',
                border: `1px solid ${t.tone === 'er' ? 'var(--er)' : t.tone === 'ok' ? 'var(--ac)' : 'var(--line)'}`,
                color: 'var(--tx)',
                borderRadius: 14,
                padding: '12px 14px',
                fontSize: 13,
                fontWeight: 700,
                boxShadow: '0 10px 28px rgba(0,0,0,0.45)',
              }}
            >
              {t.message}
            </div>
          ))}
        </div>
      )}
    </ToastContext.Provider>
  );
};

export function useToast() {
  return useContext(ToastContext);
}
