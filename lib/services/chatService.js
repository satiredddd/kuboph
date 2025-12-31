import { db } from '../firebase';
import { 
  collection, 
  addDoc, 
  query, 
  orderBy, 
  onSnapshot,
  updateDoc,
  doc,
  serverTimestamp,
  getDoc,
  setDoc,
} from 'firebase/firestore';

export const chatService = {
  // Get user display name from users collection
  async getUserDisplayName(userId) {
    try {
      const userDoc = await getDoc(doc(db, 'users', userId));
      if (userDoc.exists()) {
        const userData = userDoc.data();
        return userData.displayName || userData.email || 'Unknown User';
      }
      return 'Unknown User';
    } catch (error) {
      console.error('Error getting user display name:', error);
      return 'Unknown User';
    }
  },

  // Subscribe to all conversations with real usernames
  subscribeToConversations(callback) {
    const conversationsRef = collection(db, 'conversations');
    
    return onSnapshot(conversationsRef, async (snapshot) => {
      const conversations = [];
      
      for (const docSnap of snapshot.docs) {
        const data = docSnap.data();
        
        // Fetch actual username from users collection
        const userName = await this.getUserDisplayName(data.userId);
        
        conversations.push({
          id: docSnap.id,
          userId: data.userId,
          userName: userName,
          lastMessage: data.lastMessage || '',
          timestamp: data.timestamp?.toMillis() || Date.now(),
          unreadByAdmin: data.unreadByAdmin || 0,
        });
      }
      
      // Sort by most recent
      conversations.sort((a, b) => b.timestamp - a.timestamp);
      
      callback(conversations);
    });
  },

  // Subscribe to messages for a specific user
  subscribeToMessages(userId, callback) {
    const messagesRef = collection(db, 'conversations', userId, 'messages');
    const q = query(messagesRef, orderBy('timestamp', 'asc'));
    
    return onSnapshot(q, (snapshot) => {
      const messages = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
        timestamp: doc.data().timestamp?.toMillis() || Date.now(),
      }));
      
      callback(messages);
    });
  },

  // Send message from admin
  async sendAdminMessage(userId, messageText) {
    try {
      const messagesRef = collection(db, 'conversations', userId, 'messages');
      const conversationRef = doc(db, 'conversations', userId);
      
      // Add message
      await addDoc(messagesRef, {
        text: messageText,
        isAdmin: true,
        timestamp: serverTimestamp(),
        read: false,
      });
      
      // Update conversation
      await setDoc(conversationRef, {
        userId: userId,
        lastMessage: messageText,
        timestamp: serverTimestamp(),
        unreadByUser: true,
        unreadByAdmin: 0,
      }, { merge: true });
      
      return { success: true };
    } catch (error) {
      console.error('Error sending message:', error);
      return { success: false, error };
    }
  },

  // Mark messages as read by admin
  async markAsRead(userId) {
    try {
      const conversationRef = doc(db, 'conversations', userId);
      await updateDoc(conversationRef, {
        unreadByAdmin: 0,
      });
    } catch (error) {
      console.error('Error marking as read:', error);
    }
  },
};