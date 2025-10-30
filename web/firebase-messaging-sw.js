// web/firebase-messaging-sw.js
console.log('Service worker script started');

try {
  importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-app.js');
  console.log('Firebase App script loaded');
} catch (e) {
  console.error('Error loading Firebase App script:', e);
}

try {
  importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-messaging.js');
  console.log('Firebase Messaging script loaded');
} catch (e) {
  console.error('Error loading Firebase Messaging script:', e);
}

try {
  // Initialize Firebase in the service worker
  firebase.initializeApp({
    apiKey: "AIzaSyB-DNsnCCGaOrCXKaYceUaxQzlqQrvEdN8",
    authDomain: "courthouse-connect.firebaseapp.com",
    projectId: "courthouse-connect",
    storageBucket: "courthouse-connect.appspot.com",
    messagingSenderId: "118704533700",
    appId: "1:118704533700:web:fe038c7854e0aa02dc1991",
    measurementId: "G-X2W1Y7CS6H"
  });
  console.log('Firebase initialized successfully');
} catch (e) {
  console.error('Error initializing Firebase:', e);
}

try {
  const messaging = firebase.messaging();
  console.log('Messaging initialized');

  // Handle background messages
  messaging.onBackgroundMessage((payload) => {
    console.log('[firebase-messaging-sw.js] Received background message ', payload);
    const notificationTitle = payload.notification.title;
    const notificationOptions = {
      body: payload.notification.body,
      icon: '/favicon.png'
    };
    self.registration.showNotification(notificationTitle, notificationOptions);
  });
  console.log('Background message handler set up');
} catch (e) {
  console.error('Error setting up messaging:', e);
}