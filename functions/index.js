/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const cors = require('cors')({ origin: true });
const { v4: uuidv4 } = require('uuid');
const { spawn } = require('child_process');

admin.initializeApp();

// Helper function to get user ID from token
const getUserIdFromToken = async (token) => {
  try {
    const decodedToken = await admin.auth().verifyIdToken(token);
    return decodedToken.uid;
  } catch (error) {
    throw new Error('Invalid token');
  }
};

// Helper function to validate request
const validateRequest = async (req) => {
  if (!req.headers.authorization) {
    throw new Error('No token provided');
  }
  const token = req.headers.authorization.split('Bearer ')[1];
  return await getUserIdFromToken(token);
};

// Analytics Dashboard API
exports.analyticsDashboard = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    try {
      const userId = await validateRequest(req);
      
      // Python 스크립트 실행
      const pythonProcess = spawn('python', ['analytics/src/dashboard.py']);
      
      let output = '';
      
      pythonProcess.stdout.on('data', (data) => {
        output += data.toString();
      });
      
      pythonProcess.stderr.on('data', (data) => {
        console.error(`Error: ${data}`);
      });
      
      pythonProcess.on('close', (code) => {
        if (code !== 0) {
          res.status(500).json({ error: 'Failed to run analytics dashboard' });
          return;
        }
        res.json({ output });
      });
    } catch (error) {
      res.status(401).json({ error: error.message });
    }
  });
});

// Projects API
exports.projects = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    try {
      const userId = await validateRequest(req);
      const db = admin.firestore();
      const projectsRef = db.collection('projects').where('userId', '==', userId);

      switch (req.method) {
        case 'GET':
          const snapshot = await projectsRef.get();
          const projects = [];
          snapshot.forEach(doc => {
            projects.push({ id: doc.id, ...doc.data() });
          });
          res.json(projects);
          break;

        case 'POST':
          const { name, description } = req.body;
          if (!name) {
            res.status(400).json({ error: 'Name is required' });
            return;
          }

          const newProject = {
            id: uuidv4(),
            name,
            description: description || '',
            userId,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          };

          await db.collection('projects').doc(newProject.id).set(newProject);
          res.status(201).json(newProject);
          break;

        default:
          res.status(405).json({ error: 'Method not allowed' });
      }
    } catch (error) {
      res.status(401).json({ error: error.message });
    }
  });
});

// Project API
exports.project = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    try {
      const userId = await validateRequest(req);
      const projectId = req.params[0];
      const db = admin.firestore();
      const projectRef = db.collection('projects').doc(projectId);

      switch (req.method) {
        case 'GET':
          const doc = await projectRef.get();
          if (!doc.exists) {
            res.status(404).json({ error: 'Project not found' });
            return;
          }
          const project = doc.data();
          if (project.userId !== userId) {
            res.status(403).json({ error: 'Unauthorized' });
            return;
          }
          res.json({ id: doc.id, ...project });
          break;

        case 'PUT':
          const { name, description } = req.body;
          const updateData = {
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          };
          if (name !== undefined) updateData.name = name;
          if (description !== undefined) updateData.description = description;

          await projectRef.update(updateData);
          const updatedDoc = await projectRef.get();
          res.json({ id: updatedDoc.id, ...updatedDoc.data() });
          break;

        case 'DELETE':
          await projectRef.delete();
          res.status(204).send();
          break;

        default:
          res.status(405).json({ error: 'Method not allowed' });
      }
    } catch (error) {
      res.status(401).json({ error: error.message });
    }
  });
});
