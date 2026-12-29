// SeMo Chat Firebase bootstrap (non-invasive during migration).
// Supabase remains the active backend until each feature is migrated and tested.
import { initializeApp, getApps } from "https://www.gstatic.com/firebasejs/13.5.1/firebase-app.js";
import { getAuth } from "https://www.gstatic.com/firebasejs/13.5.1/firebase-auth.js";
import { getFirestore } from "https://www.gstatic.com/firebasejs/13.5.1/firebase-firestore.js";

const firebaseConfig = {
  apiKey: "AIzaSyC_WAsvS47FVOwGqukhHlj3M4AmPtxdlgY",
  authDomain: "semo-chat-e91eb.firebaseapp.com",
  projectId: "semo-chat-e91eb",
  storageBucket: "semo-chat-e91eb.firebasestorage.app",
  messagingSenderId: "835353482312",
  appId: "1:835353482312:web:826fe847f9e4b25b53f47d",
  measurementId: "G-Z5LYD5JJC8"
};

try {
  const app = getApps().length ? getApps()[0] : initializeApp(firebaseConfig);
  const auth = getAuth(app);
  const db = getFirestore(app);
  window.semoFirebase = { app, auth, db, ready: true };
  window.dispatchEvent(new CustomEvent("semo-firebase-ready", {
    detail: { projectId: firebaseConfig.projectId }
  }));
  console.info("SeMo Chat Firebase initialized:", firebaseConfig.projectId);
} catch (error) {
  window.semoFirebase = { ready: false, error };
  console.error("SeMo Chat Firebase initialization failed:", error);
}
