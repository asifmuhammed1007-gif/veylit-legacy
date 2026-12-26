import express from 'express';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = process.env.PORT || 3000;
const HOST = '0.0.0.0';

const siteDir = path.join(__dirname, 'site');

// Serve static assets from the site directory
app.use(express.static(siteDir, {
  extensions: ['html'],
  index: 'index.html',
  maxAge: '1h'
}));

// Explicit clean route handlers
app.get('/send-files-mac-to-windows', (req, res) => {
  res.sendFile(path.join(siteDir, 'send-files-mac-to-windows', 'index.html'));
});

app.get('/comment-privacy', (req, res) => {
  res.sendFile(path.join(siteDir, 'comment-privacy', 'index.html'));
});

// Fallback route
app.use((req, res) => {
  res.sendFile(path.join(siteDir, 'index.html'));
});

app.listen(PORT, HOST, () => {
  console.log(`Veylit server running on http://${HOST}:${PORT}`);
});
