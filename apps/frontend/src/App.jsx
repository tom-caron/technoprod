import React, { useState } from 'react';
import { createRoot } from 'react-dom/client';
import './style.css';

function App() {
  const [clientId, setClientId] = useState('C-001');
  const [montant, setMontant] = useState('129.90');
  const [result, setResult] = useState(null);
  const [loading, setLoading] = useState(false);

  async function submitOrder(event) {
    event.preventDefault();
    setLoading(true);
    setResult(null);

    try {
      const response = await fetch('/api/commandes', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ client_id: clientId, montant: Number(montant) }),
      });
      const data = await response.json();
      setResult({ ok: response.ok, data });
    } catch (error) {
      setResult({ ok: false, data: { error: error.message } });
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="page">
      <section className="card">
        <p className="eyebrow">Cloud-native Azure</p>
        <h1>TechShop</h1>
        <p className="intro">
          Frontend React servi par Nginx, API FastAPI sur AKS, Service Bus,
          Azure Function, SQL Database et pipeline ADF.
        </p>

        <form onSubmit={submitOrder} className="form">
          <label>
            Client ID
            <input value={clientId} onChange={(e) => setClientId(e.target.value)} />
          </label>
          <label>
            Montant
            <input value={montant} onChange={(e) => setMontant(e.target.value)} type="number" step="0.01" />
          </label>
          <button disabled={loading}>{loading ? 'Envoi...' : 'Créer une commande'}</button>
        </form>

        {result && (
          <pre className={result.ok ? 'success' : 'error'}>
            {JSON.stringify(result.data, null, 2)}
          </pre>
        )}
      </section>
    </main>
  );
}

createRoot(document.getElementById('root')).render(<App />);
