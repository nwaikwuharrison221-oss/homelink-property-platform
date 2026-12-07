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
  getDoc,
  getDocs,
  collection,
  query,
  where,
  writeBatch,
  serverTimestamp,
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

const HOTEL_OWNER_UID = "hotel-owner-001";
const HOTEL_ID = "hotel-test-001";

async function seedHotelOwner(uid = HOTEL_OWNER_UID, approved = true) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    await setDoc(doc(db, "users", uid), {
      role: "hotel_owner",
      roles: ["hotel_owner"],
      activeRole: "hotel_owner",
      isActive: true,
      roleApprovalStatus: approved ? "approved" : "pending",
    });

    await setDoc(doc(db, "properties", HOTEL_ID), {
      ownerId: uid,
      category: "Hotel/Lodge",
      approvalStatus: "pending",
      title: "Test Hotel",
    });
  });
}

function hotelApplication(uid = HOTEL_OWNER_UID) {
  return {
    hotelId: HOTEL_ID,
    hotelName: "Test Hotel",
    ownerId: uid,
    ownerEmail: "hotel@example.com",
    licenceReference: "LIC-001",
    identificationType: "National ID",
    identificationNumber: "TEST-12345",
    physicalAddress: "Asaba, Delta State",
    declarationAccepted: true,
    verificationStatus: "pending",
    submittedAt: new Date(),
    reviewedAt: null,
    reviewedBy: null,
    rejectionReason: "",
  };
}

async function seedApplication(uid = HOTEL_OWNER_UID, status = "pending") {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();

    await setDoc(doc(db, "hotel_verifications", HOTEL_ID), {
      ...hotelApplication(uid),
      verificationStatus: status,
    });
  });
}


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

  test("An approved hotel owner can submit a verification application", async () => {
    await seedHotelOwner();

    const db = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();
    const batch = writeBatch(db);

    batch.set(
      doc(db, "hotel_verifications", HOTEL_ID),
      hotelApplication()
    );

    batch.update(doc(db, "properties", HOTEL_ID), {
      verificationStatus: "pending",
      verificationSubmittedAt: serverTimestamp(),
      verificationReviewedAt: null,
      verificationReviewedBy: null,
      verificationRejectionReason: "",
    });

    await assertSucceeds(batch.commit());
  });

  test("An unapproved hotel owner cannot submit verification", async () => {
    await seedHotelOwner(HOTEL_OWNER_UID, false);

    const db = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

    await assertFails(
      setDoc(
        doc(db, "hotel_verifications", HOTEL_ID),
        hotelApplication()
      )
    );
  });

  test("A hotel owner can read their own application", async () => {
    await seedApplication();

    const db = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

    await assertSucceeds(
      getDoc(doc(db, "hotel_verifications", HOTEL_ID))
    );
  });
  test("A hotel owner cannot directly approve their own property", async () => {
    await seedHotelOwner();

    const ownerDb = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

    await assertFails(
      updateDoc(doc(ownerDb, "properties", HOTEL_ID), {
        verificationStatus: "approved",
        verificationReviewedAt: new Date(),
        verificationReviewedBy: HOTEL_OWNER_UID,
        verificationRejectionReason: "",
      })
    );
  });
    test("A hotel owner can edit ordinary hotel listing details", async () => {
      await seedHotelOwner();

      const ownerDb = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

      await assertSucceeds(
        updateDoc(doc(ownerDb, "properties", HOTEL_ID), {
          title: "Updated Test Hotel",
        })
      );
    });

  test("Another hotel owner cannot read a private application", async () => {
    await seedApplication(HOTEL_OWNER_UID);

    const db = testEnv.authenticatedContext(OTHER_UID).firestore();

    await assertFails(
      getDoc(doc(db, "hotel_verifications", HOTEL_ID))
    );
  });

  test("The administrator can read pending hotel applications", async () => {
    await seedApplication();

    const db = testEnv.authenticatedContext(ADMIN_UID).firestore();

    const pendingQuery = query(
      collection(db, "hotel_verifications"),
      where("verificationStatus", "==", "pending")
    );

    await assertSucceeds(getDocs(pendingQuery));
  });

  test("Only the administrator can approve a hotel application", async () => {
    await seedApplication();

    const ownerDb = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

    await assertFails(
      updateDoc(doc(ownerDb, "hotel_verifications", HOTEL_ID), {
        verificationStatus: "approved",
        reviewedAt: serverTimestamp(),
        reviewedBy: HOTEL_OWNER_UID,
        rejectionReason: "",
      })
    );

    const adminDb = testEnv.authenticatedContext(ADMIN_UID).firestore();

    await assertSucceeds(
      updateDoc(doc(adminDb, "hotel_verifications", HOTEL_ID), {
        verificationStatus: "approved",
        reviewedAt: serverTimestamp(),
        reviewedBy: ADMIN_UID,
        rejectionReason: "",
      })
    );
  });
    test("The administrator can reject a hotel application", async () => {
      await seedApplication();

      const adminDb = testEnv.authenticatedContext(ADMIN_UID).firestore();

      await assertSucceeds(
        updateDoc(doc(adminDb, "hotel_verifications", HOTEL_ID), {
          verificationStatus: "rejected",
          reviewedAt: serverTimestamp(),
          reviewedBy: ADMIN_UID,
          rejectionReason: "Hotel licence document is unclear.",
        })
      );
    });

  test("A hotel owner can resubmit a rejected application", async () => {
    await seedHotelOwner();
    await seedApplication(HOTEL_OWNER_UID, "rejected");

    const db = testEnv.authenticatedContext(HOTEL_OWNER_UID).firestore();

    await assertSucceeds(
      setDoc(
        doc(db, "hotel_verifications", HOTEL_ID),
        {
          ...hotelApplication(),
          submittedAt: serverTimestamp(),
        }
      )
    );
   });
 });