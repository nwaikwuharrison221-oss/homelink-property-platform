const { before, after, beforeEach, describe, test } = require("node:test");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");

const {
  doc,
  setDoc,
  deleteDoc,
  updateDoc,
} = require("firebase/firestore");

const fs = require("fs");
const path = require("path");

const PROJECT_ID = "homelink-ea814";
const ADMIN_UID = "mJW8tzx2pbeWkitp3sqrO9fNGqQ2";
const USER_UID = "test-user-001";
const OTHER_UID = "test-user-002";

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(
        path.resolve(__dirname, "../firestore.rules"),
        "utf8"
      ),
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

describe("HomeLink Firestore Security Rules", () => {
  test("A normal user cannot make themselves an administrator", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "users", USER_UID), {
        role: "tenant",
        roles: ["tenant"],
        activeRole: "tenant",
        isAdmin: false,
      });
    });

    await assertFails(
      updateDoc(doc(db, "users", USER_UID), {
        isAdmin: true,
        role: "admin",
        roles: ["admin"],
        activeRole: "admin",
      })
    );
  });

  test("The first administrator cannot delete their own profile", async () => {
    const db = testEnv.authenticatedContext(ADMIN_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "users", ADMIN_UID), {
        role: "admin",
      });
    });

    await assertFails(
      deleteDoc(doc(db, "users", ADMIN_UID))
    );
  });

  test("A normal user cannot delete another user's profile", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "users", OTHER_UID), {
        role: "tenant",
      });
    });

    await assertFails(
      deleteDoc(doc(db, "users", OTHER_UID))
    );
  });

  test("A user cannot approve their own landlord role", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "users", USER_UID), {
        role: "tenant",
        roles: ["tenant"],
        activeRole: "tenant",
        requestedRole: "landlord",
        roleApprovalStatus: "pending",
      });
    });

    await assertFails(
      updateDoc(doc(db, "users", USER_UID), {
        role: "landlord",
        roles: ["tenant", "landlord"],
        activeRole: "landlord",
        roleApprovalStatus: "approved",
      })
    );
  });

  test("The administrator can delete another user's profile", async () => {
    const db = testEnv.authenticatedContext(ADMIN_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "users", OTHER_UID), {
        role: "tenant",
      });
    });

    await assertSucceeds(
      deleteDoc(doc(db, "users", OTHER_UID))
    );
  });

  test("A user cannot change ownership of a favourite", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await assertSucceeds(
      setDoc(doc(db, "favorites", "favorite-001"), {
        userId: USER_UID,
        propertyId: "property-001",
      })
    );

    await assertFails(
      updateDoc(doc(db, "favorites", "favorite-001"), {
        userId: OTHER_UID,
      })
    );
  });
  test("A chat participant can send a message to the other participant", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "chats", "chat-001"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });
    });

    await assertSucceeds(
      setDoc(doc(db, "chats", "chat-001", "messages", "message-001"), {
        senderId: USER_UID,
        receiverId: OTHER_UID,
        message: "Hello",
        timestamp: new Date(),
        isRead: false,
      })
    );
  });

  test("A user cannot send a message to themselves", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "chats", "chat-002"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });
    });

    await assertFails(
      setDoc(doc(db, "chats", "chat-002", "messages", "message-002"), {
        senderId: USER_UID,
        receiverId: USER_UID,
        message: "Hello myself",
        timestamp: new Date(),
        isRead: false,
      })
    );
  });

  test("A user cannot impersonate another chat participant", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "chats", "chat-003"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });
    });

    await assertFails(
      setDoc(doc(db, "chats", "chat-003", "messages", "message-003"), {
        senderId: OTHER_UID,
        receiverId: USER_UID,
        message: "Impersonation attempt",
        timestamp: new Date(),
        isRead: false,
      })
    );
  });
  test("The receiver can mark an unread message as read", async () => {
    const db = testEnv.authenticatedContext(OTHER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();

      await setDoc(doc(adminDb, "chats", "chat-read-001"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });

      await setDoc(
        doc(adminDb, "chats", "chat-read-001", "messages", "message-001"),
        {
          senderId: USER_UID,
          receiverId: OTHER_UID,
          message: "Hello",
          timestamp: new Date(),
          isRead: false,
        }
      );
    });

    await assertSucceeds(
      updateDoc(
        doc(db, "chats", "chat-read-001", "messages", "message-001"),
        { isRead: true }
      )
    );
  });

  test("The receiver cannot mark a read message as unread", async () => {
    const db = testEnv.authenticatedContext(OTHER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();

      await setDoc(doc(adminDb, "chats", "chat-read-002"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });

      await setDoc(
        doc(adminDb, "chats", "chat-read-002", "messages", "message-002"),
        {
          senderId: USER_UID,
          receiverId: OTHER_UID,
          message: "Hello",
          timestamp: new Date(),
          isRead: true,
        }
      );
    });

    await assertFails(
      updateDoc(
        doc(db, "chats", "chat-read-002", "messages", "message-002"),
        { isRead: false }
      )
    );
  });

  test("The sender cannot mark their own message as read", async () => {
    const db = testEnv.authenticatedContext(USER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();

      await setDoc(doc(adminDb, "chats", "chat-read-003"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });

      await setDoc(
        doc(adminDb, "chats", "chat-read-003", "messages", "message-003"),
        {
          senderId: USER_UID,
          receiverId: OTHER_UID,
          message: "Hello",
          timestamp: new Date(),
          isRead: false,
        }
      );
    });

    await assertFails(
      updateDoc(
        doc(db, "chats", "chat-read-003", "messages", "message-003"),
        { isRead: true }
      )
    );
  });

  test("A non-participant cannot mark a message as read", async () => {
    const outsiderDb = testEnv.authenticatedContext("test-user-003").firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();

      await setDoc(doc(adminDb, "chats", "chat-read-004"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });

      await setDoc(
        doc(adminDb, "chats", "chat-read-004", "messages", "message-004"),
        {
          senderId: USER_UID,
          receiverId: OTHER_UID,
          message: "Private message",
          timestamp: new Date(),
          isRead: false,
        }
      );
    });

    await assertFails(
      updateDoc(
        doc(outsiderDb, "chats", "chat-read-004", "messages", "message-004"),
        { isRead: true }
      )
    );
  });

  test("The receiver cannot change message content while marking it as read", async () => {
    const receiverDb = testEnv.authenticatedContext(OTHER_UID).firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const adminDb = context.firestore();

      await setDoc(doc(adminDb, "chats", "chat-read-005"), {
        participants: [USER_UID, OTHER_UID],
        landlordId: OTHER_UID,
        tenantId: USER_UID,
        propertyId: "property-001",
      });

      await setDoc(
        doc(adminDb, "chats", "chat-read-005", "messages", "message-005"),
        {
          senderId: USER_UID,
          receiverId: OTHER_UID,
          message: "Original message",
          timestamp: new Date(),
          isRead: false,
        }
      );
    });

    await assertFails(
      updateDoc(
        doc(receiverDb, "chats", "chat-read-005", "messages", "message-005"),
        {
          isRead: true,
          message: "Changed message",
        }
      )
    );
  });
});