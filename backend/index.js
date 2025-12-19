const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');

const app = express();
app.use(cors());

// Conexión a DB (mantenemos la lógica para Docker/AWS)
const dbHost = process.env.DB_HOST || 'localhost';
mongoose.connect(`mongodb://${dbHost}:27017/helloworld_db`)
  .then(() => console.log('Conectado a Mongo!'))
  .catch(err => console.error('Error Mongo:', err));

// Modelo simple
const Message = mongoose.model('Message', { text: String });

// Inicializar DB con un mensaje si no existe
const initDB = async () => {
  const count = await Message.countDocuments();
  if (count === 0) {
    await new Message({ text: '¡Hola Mundo desde la Base de Datos (MongoDB)!' }).save();
    console.log('Mensaje inicial creado');
  }
};
initDB();

// Ruta única
app.get('/api/hello', async (req, res) => {
  try {
    const msg = await Message.findOne();
    res.json({ message: msg ? msg.text : 'Esperando datos...' });
  } catch (error) {
    res.status(500).json({ error: 'Error obteniendo datos' });
  }
});

app.listen(3000, () => console.log('Backend listo en puerto 3000'));