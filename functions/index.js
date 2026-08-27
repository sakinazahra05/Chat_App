const { setGlobalOptions } = require("firebase-functions");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

setGlobalOptions({
  maxInstances: 10,
});

exports.sendChatNotification = onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const message = event.data?.data();

    if (!message) {
      return;
    }

    const senderId = message.senderId;
    const receiverId = message.receiverId;
    const text = message.text || "New message";

    if (!receiverId || !senderId) {
      return;
    }

    // Get receiver's FCM token from Firestore.
    const receiverDoc = await admin
      .firestore()
      .collection("users")
      .doc(receiverId)
      .get();

    if (!receiverDoc.exists) {
      console.log("Receiver user does not exist:", receiverId);
      return;
    }

    const receiverData = receiverDoc.data();
    const fcmToken = receiverData?.fcmToken;

    if (!fcmToken) {
      console.log("Receiver has no FCM token:", receiverId);
      return;
    }

    // Get sender's name.
    const senderDoc = await admin
      .firestore()
      .collection("users")
      .doc(senderId)
      .get();

    const senderData = senderDoc.exists
      ? senderDoc.data()
      : {};

    const senderName = senderData?.name || "New message";

    const messagePayload = {
      token: fcmToken,

      notification: {
        title: senderName,
        body: text,
      },

      data: {
        chatId: event.params.chatId,
        messageId: event.params.messageId,
        senderId: senderId,
        receiverId: receiverId,
      },

      android: {
        priority: "high",
        notification: {
          channelId: "chat_messages",
          sound: "default",
        },
      },

      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    };

    try {
      await admin.messaging().send(messagePayload);

      console.log(
        `Notification sent to ${receiverId} for message ${event.params.messageId}`
      );
    } catch (error) {
      console.error("Error sending notification:", error);
    }
  }
);