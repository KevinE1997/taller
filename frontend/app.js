import { useState, useEffect } from 'react'

function App() {
  const [message, setMessage] = useState('Cargando...')

  // Detectar URL (Local vs Prod)
  const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:3000';

  useEffect(() => {
    fetch(`${API_URL}/api/hello`)
      .then(res => res.json())
      .then(data => setMessage(data.message))
      .catch(err => setMessage('Error conectando al backend'))
  }, [])

  return (
    <div style={{ 
      display: 'flex', 
      justifyContent: 'center', 
      alignItems: 'center', 
      height: '100vh', 
      flexDirection: 'column',
      fontFamily: 'Arial, sans-serif'
    }}>
      <h1>Proyecto Final DevOps</h1>
      <h2 style={{ color: '#007bff' }}>{message}</h2>
      <p>Arquitectura: React + Node + MongoDB</p>
    </div>
  )
}

export default App