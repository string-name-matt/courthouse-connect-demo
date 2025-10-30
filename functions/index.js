// functions/index.js
const admin = require("firebase-admin");

// Import 2nd-gen Firebase Functions (v2)
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");

const { DateTime } = require("luxon");

if (admin.apps.length === 0) {
  admin.initializeApp();
}

// ===== UID migration helpers =====
const db = admin.firestore();
const BUSINESS_ID = "courthouse_club_fitness";
const base = db.collection("businesses").doc(BUSINESS_ID);

async function getUidForEmail(emailLower) {
  // (a) alias doc
  const alias = await base.collection("email_aliases").doc(emailLower).get();
  if (alias.exists) {
    const uid = alias.data()?.uid;
    if (uid) return uid;
  }
  // (b) Auth lookup
  try {
    const u = await admin.auth().getUserByEmail(emailLower);
    return u.uid;
  } catch {
    return null; // not found
  }
}

async function upsertAlias(emailLower, uid, currentEmailLower) {
  await base.collection("email_aliases").doc(emailLower).set({
    uid,
    currentEmail: currentEmailLower,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });
}

const { google } = require("googleapis");

// Auth with your service account key
const auth = new google.auth.GoogleAuth({
  keyFile: "service-account-marketing.json",
  scopes: ["https://www.googleapis.com/auth/drive"],
});

exports.createSectionFolder = onCall(async (request) => {
  const { projectName, sectionName, creatorEmail } = request.data;

  if (!projectName || !sectionName || !creatorEmail) {
    throw new HttpsError("invalid-argument", "Missing fields");
  }

  const authClient = await auth.getClient();
  const drive = google.drive({ version: "v3", auth: authClient });

  // Step 1: Ensure project folder exists
  const parentQuery = await drive.files.list({
    q: `name='${projectName}' and mimeType='application/vnd.google-apps.folder' and trashed=false`,
    fields: "files(id, name)",
  });

  let parentFolderId;
  if (parentQuery.data.files.length > 0) {
    parentFolderId = parentQuery.data.files[0].id;
  } else {
    const newParent = await drive.files.create({
      requestBody: {
        name: projectName,
        mimeType: "application/vnd.google-apps.folder",
      },
      fields: "id",
    });
    parentFolderId = newParent.data.id;
  }

  // Step 2: Create the section folder
  const newFolder = await drive.files.create({
    requestBody: {
      name: sectionName,
      mimeType: "application/vnd.google-apps.folder",
      parents: [parentFolderId],
    },
    fields: "id",
  });

  const folderId = newFolder.data.id;

  // Step 3: Share with project creator
  await drive.permissions.create({
    fileId: folderId,
    requestBody: {
      type: "user",
      role: "writer",
      emailAddress: creatorEmail,
    },
  });

  return { folderId };
});


exports.sendScheduledArticleNotifications = onSchedule(
  {
    schedule: "every 5 minutes",
    timeZone: "America/Los_Angeles",
    region: "us-west1",
  },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const articlesRef = admin
      .firestore()
      .collection("businesses")
      .doc("courthouse_club_fitness")
      .collection("articles");

    const snapshot = await articlesRef
      .where("startDateTime", "<=", now)
      .where("notificationSent", "==", false)
      .get();

    const batch = admin.firestore().batch();

    for (const doc of snapshot.docs) {
      const article = doc.data();
      const articleId = doc.id;

      await sendNotificationForArticle(article, articleId);
      batch.update(doc.ref, { notificationSent: true });
    }

    await batch.commit();
    console.log(`✅ Notified ${snapshot.size} scheduled article(s)`);
  }
);

async function sendNotificationForArticle(article, articleId) {
  const usersRef = admin
    .firestore()
    .collection("businesses")
    .doc("courthouse_club_fitness")
    .collection("authorized_users");

  let userSnapshot;

  if (article.targetInstructors) {
    userSnapshot = await usersRef.where("isInstructor", "==", true).get();
  } else if (article.targetJobTitles?.length > 0) {
    userSnapshot = await usersRef
      .where("jobTitle", "in", article.targetJobTitles)
      .get();
  } else {
    userSnapshot = await usersRef.get();
  }

  const recipients = [];

  for (const userDoc of userSnapshot.docs) {
    const userId = userDoc.id;

    const settingsDoc = await admin
      .firestore()
      .collection("businesses")
      .doc("courthouse_club_fitness")
      .collection("authorized_users")
      .doc(userId)
      .collection("settings")
      .doc("notification_settings")
      .get();

    const settings = settingsDoc.exists ? settingsDoc.data() : {};

    // Skip if article notifications are disabled
    if (settings.allowArticleNotifications === false) {
      console.log(`Skipping ${userId} (article notifications disabled)`);
      continue;
    }

    recipients.push(userId);
  }

  if (recipients.length === 0) {
    console.log("No eligible recipients for this article.");
    return;
  }

  const notification = {
    recipientIds: recipients,
    message: `New Article: ${article.title}`,
    type: "general",
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
    readBy: [],
    dismissedBy: [],
    data: {
      type: "article",
      articleId: articleId,
    },
  };

  await admin
    .firestore()
    .collection("businesses")
    .doc("courthouse_club_fitness")
    .collection("notifications")
    .add(notification);

  console.log(`Sent article notification to ${recipients.length} user(s).`);
}



exports.generateRecurringClasses = onSchedule(
  {
    schedule: "every day 23:41", // Runs daily at 23:41 Pacific Time
    timeZone: "America/Los_Angeles",
    region: "us-west1",
    memory: "256MB",
    timeoutSeconds: 540,
  },
  async (_context) => {
    try {
      console.log("Starting generateRecurringClasses function");

      const now = DateTime.now().setZone("America/Los_Angeles");
      const startOfToday = now.startOf("day");
      const fourWeeksFromNow = startOfToday.plus({ days: 28 });

      const recurringRef = admin
        .firestore()
        .collection("businesses")
        .doc("courthouse_club_fitness")
        .collection("recurring_class_instances");

      const classInstancesRef = admin
        .firestore()
        .collection("businesses")
        .doc("courthouse_club_fitness")
        .collection("class_instances");

      const recurringSnapshot = await recurringRef.get();
      console.log(`Found ${recurringSnapshot.size} recurring class rules`);

      const batch = admin.firestore().batch();
      let generatedCount = 0;

      for (const doc of recurringSnapshot.docs) {
        const rule = doc.data();
        const { classId, startTime, endTime, location, instructor, daysOfWeek, startDate, endDate } = rule;

        // Parse the time strings
        const [startHourMinute, startPeriod] = startTime.split(" ");
        const [startHour, startMinute] = startHourMinute.split(":").map(Number);
        const [endHourMinute, endPeriod] = endTime.split(" ");
        const [endHour, endMinute] = endHourMinute.split(":").map(Number);

        // Convert hours to 24-hour format
        const adjustedStartHour =
          startPeriod === "PM" && startHour !== 12 ? startHour + 12 : (startPeriod === "AM" && startHour === 12 ? 0 : startHour);
        const adjustedEndHour =
          endPeriod === "PM" && endHour !== 12 ? endHour + 12 : (endPeriod === "AM" && endHour === 12 ? 0 : endHour);

        const ruleStartDate = DateTime.fromJSDate(startDate.toDate()).setZone("America/Los_Angeles");
        const ruleEndDate = endDate ? DateTime.fromJSDate(endDate.toDate()).setZone("America/Los_Angeles") : null;
        const effectiveStart = ruleStartDate > startOfToday ? ruleStartDate : startOfToday;
        const effectiveEnd = ruleEndDate && ruleEndDate < fourWeeksFromNow ? ruleEndDate : fourWeeksFromNow;

        const dayIndices = daysOfWeek.map((day) =>
          ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"].indexOf(day)
        );
        console.log(`Days of week for rule ${doc.id}: ${daysOfWeek}, mapped to indices: ${dayIndices}`);

        let currentDate = effectiveStart;
        while (currentDate <= effectiveEnd) {
          const dayOfWeek = currentDate.weekday % 7; // Luxon: Monday=1, ..., Sunday=7; map to Sunday=0, ..., Saturday=6
          if (dayIndices.includes(dayOfWeek)) {
            // Create DateTime in America/Los_Angeles
            const startDateTimeLocal = DateTime.fromObject(
              {
                year: currentDate.year,
                month: currentDate.month,
                day: currentDate.day,
                hour: adjustedStartHour,
                minute: startMinute,
                second: 0, // Zero out seconds
                millisecond: 0, // Zero out milliseconds
              },
              { zone: "America/Los_Angeles" }
            );
            const endDateTimeLocal = DateTime.fromObject(
              {
                year: currentDate.year,
                month: currentDate.month,
                day: currentDate.day,
                hour: adjustedEndHour,
                minute: endMinute,
                second: 0, // Zero out seconds
                millisecond: 0, // Zero out milliseconds
              },
              { zone: "America/Los_Angeles" }
            );

            // Convert to JS Date for Firestore Timestamp
            const startDateTime = startDateTimeLocal.toJSDate();
            const endDateTime = endDateTimeLocal.toJSDate();

            // Skip if startDateTime is in the past
            if (startDateTimeLocal < now) {
              console.log(`Skipping past instance on ${startDateTimeLocal.toISO()} for rule ${doc.id}`);
              currentDate = currentDate.plus({ days: 1 });
              continue;
            }

            // Check for existing instance within a 1-minute window to account for minor timestamp differences
            const startTimeLowerBound = startDateTimeLocal.minus({ seconds: 30 }).toJSDate();
            const startTimeUpperBound = startDateTimeLocal.plus({ seconds: 30 }).toJSDate();

            const existingSnapshot = await classInstancesRef
              .where("classId", "==", classId)
              .where("startTime", ">=", admin.firestore.Timestamp.fromDate(startTimeLowerBound))
              .where("startTime", "<=", admin.firestore.Timestamp.fromDate(startTimeUpperBound))
              .where("location", "==", location)
              .where("recurringRuleId", "==", doc.id)
              .get();

            if (existingSnapshot.empty) {
              const instanceRef = classInstancesRef.doc();
              batch.set(instanceRef, {
                classId: classId,
                startTime: admin.firestore.Timestamp.fromDate(startDateTime),
                endTime: admin.firestore.Timestamp.fromDate(endDateTime),
                location: location,
                instructor: instructor,
                attendance: [],
                subRequested: false,
                status: "upcoming",
                classCount: null,
                recurringRuleId: doc.id,
              });
              generatedCount++;
              console.log(`Generated instance on ${startDateTimeLocal.toISO()} for rule ${doc.id}`);
            } else {
              console.log(`Skipped duplicate instance on ${startDateTimeLocal.toISO()} for rule ${doc.id}, found ${existingSnapshot.size} existing instances`);
            }
          }
          currentDate = currentDate.plus({ days: 1 });
        }
      }

      if (generatedCount > 0) {
        console.log(`Committing batch with ${generatedCount} new class instances`);
        await batch.commit();
        console.log(`Successfully generated ${generatedCount} class instances`);
      } else {
        console.log("No new class instances to generate");
      }

      return {
        status: "success",
        generatedCount: generatedCount,
      };
    } catch (error) {
      console.error("Error in generateRecurringClasses:", error);
      throw new Error(`Failed to generate recurring classes: ${error.message}`);
    }
  }
);

exports.expireSubRequests = onSchedule(
  {
    schedule: "every 60 minutes", // Runs every 60 minutes
    timeZone: "America/Los_Angeles",
    region: "us-west1",
    memory: "256MB",
    timeoutSeconds: 540
  },
  async (_context) => {
    try {
      console.log("Starting expireSubRequests function");

      const now = new Date();
      const thirtyMinutesFromNow = new Date(now.getTime() + 30 * 60 * 1000);
      const twentyMinutesAgo = new Date(now.getTime() - 20 * 60 * 1000);

      const classInstancesRef = admin
          .firestore()
          .collection("businesses")
          .doc("courthouse_club_fitness")
          .collection("class_instances");

      const notificationRef = admin
          .firestore()
          .collection("businesses")
          .doc("courthouse_club_fitness")
          .collection("notifications");

      // Part 1: Expire sub requests
      console.log("Querying class_instances for sub request expiration");

      const thirtyMinutesFromNowTimestamp =
          admin.firestore.Timestamp.fromDate(thirtyMinutesFromNow);

      const subRequestSnapshot = await classInstancesRef
          .where("subRequested", "==", true)
          .where("status", "==", "sub_pending")
          .where("startTime", "<=", thirtyMinutesFromNowTimestamp)
          .get();

      console.log(`Found ${subRequestSnapshot.size} sub requests to expire`);

      const subRequestBatch = admin.firestore().batch();

      subRequestSnapshot.forEach((doc) => {
        console.log(`Expiring sub request for class instance ${doc.id}`);
        subRequestBatch.update(doc.ref, {
          subRequested: false,
          subRequestedBy: null,
          status: "upcoming",
        });
      });

      if (!subRequestSnapshot.empty) {
        console.log("Committing batch update for sub request expiration");
        await subRequestBatch.commit();
        console.log(`Successfully expired ${subRequestSnapshot.size} sub requests`);
      } else {
        console.log("No sub requests to expire");
      }

      // Part 2: Update status to "needs_class_count" for classes past start time
      console.log("Querying class_instances for needs_class_count update");

      const nowTimestamp = admin.firestore.Timestamp.fromDate(now);

      const classCountSnapshot = await classInstancesRef
          .where("startTime", "<=", nowTimestamp)
          .where("status", "in", ["upcoming", "sub_pending"])
          .get();

      console.log(`Found ${classCountSnapshot.size} classes to update to needs_class_count`);

      const classCountBatch = admin.firestore().batch();

      classCountSnapshot.forEach((doc) => {
        console.log(`Updating status to needs_class_count for class instance ${doc.id}`);
        classCountBatch.update(doc.ref, {
          status: "needs_class_count",
        });
      });

      if (!classCountSnapshot.empty) {
        console.log("Committing batch update for needs_class_count");
        await classCountBatch.commit();
        console.log(`Successfully updated ${classCountSnapshot.size} classes to needs_class_count`);
      } else {
        console.log("No classes to update to needs_class_count");
      }

      // Part 3: Send class count reminder 20 minutes after class ends
      console.log("Querying class_instances for class count reminder");

      const twentyMinutesAgoTimestamp = admin.firestore.Timestamp.fromDate(twentyMinutesAgo);
      const nowTimestampForReminder = admin.firestore.Timestamp.fromDate(now);

      const reminderSnapshot = await classInstancesRef
          .where("endTime", "<=", nowTimestampForReminder) // Class has ended
          .where("endTime", ">=", twentyMinutesAgoTimestamp) // Ended within the last 20 minutes
          .where("classCount", "==", null) // Class count not yet submitted
          .where("classCountReminderSent", "==", false) // Reminder not yet sent
          .get();

      console.log(`Found ${reminderSnapshot.size} classes needing a class count reminder`);

      const reminderBatch = admin.firestore().batch();

      for (const doc of reminderSnapshot.docs) {
        const instance = doc.data();
        const instructorEmail = instance.instructor;
        if (instructorEmail) {
          console.log(`Sending class count reminder for class instance ${doc.id} to ${instructorEmail}`);
          
          // TODO(uid-migration): resolve email to UID first for notifications
          const uid = await getUidForEmail(instructorEmail.toLowerCase());
          const recipientId = uid || instructorEmail; // fallback to email during migration
          
          reminderBatch.set(notificationRef.doc(), {
            recipientId: recipientId,
            message: `Class count needed for your class on ${new Date(instance.startTime.toDate()).toLocaleString()}`,
            type: "reminder",
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
            read: false,
            data: {
              instanceId: doc.id,
            },
          });

          // Mark the class instance as having sent the reminder
          reminderBatch.update(doc.ref, {
            classCountReminderSent: true,
          });
        }
      }

      if (!reminderSnapshot.empty) {
        console.log("Committing batch for class count reminders");
        await reminderBatch.commit();
        console.log(`Successfully sent ${reminderSnapshot.size} class count reminders`);
      } else {
        console.log("No class count reminders to send");
      }

      return {
        status: "success",
        expiredSubRequests: subRequestSnapshot.size,
        updatedToNeedsClassCount: classCountSnapshot.size,
        classCountRemindersSent: reminderSnapshot.size,
      };
    } catch (error) {
      console.error("Error in expireSubRequests:", error);
      throw new Error(`Failed to process sub requests or class counts: ${error.message}`);
    }
  }
);

// ===== Callable: provision or create user by email =====
exports.provisionOrCreateUser = onCall(async (request) => {
  console.log("provisionOrCreateUser called");
  console.log("Auth context available:", !!request.auth);

  // TEMPORARY WORKAROUND: Skip admin verification for emergency use
  // TODO: Fix the Firebase Auth integration and re-enable proper admin verification
  console.log("USING TEMPORARY ADMIN BYPASS - FIX BEFORE PRODUCTION");

  console.log("Extracting data from request...");
  const { email, displayName, fields = {} } = request.data || {};
  console.log("Email:", email);
  console.log("DisplayName:", displayName);
  console.log("Fields keys:", Object.keys(fields || {}));
  
  if (!email) {
    console.log("ERROR: No email provided");
    throw new HttpsError("invalid-argument", "email is required.");
  }
  const emailLower = String(email).toLowerCase();
  console.log("Email (lowercase):", emailLower);

  // find-or-create Auth user
  console.log("Looking up/creating Firebase Auth user...");
  let uid;
  try {
    const u = await admin.auth().getUserByEmail(emailLower);
    uid = u.uid;
    console.log("Found existing user with UID:", uid);
  } catch {
    console.log("User not found, creating new user...");
    try {
      const u = await admin.auth().createUser({ email: emailLower, displayName });
      uid = u.uid;
      console.log("Created new user with UID:", uid);
    } catch (createError) {
      console.log("Error creating user:", createError);
      throw createError;
    }
  }

  // upsert Firestore authorized_users/{uid}
  console.log("Creating Firestore document...");
  const userDoc = {
    uid,
    primaryEmail: emailLower,
    displayName: displayName || admin.firestore.FieldValue.delete(),
    ...fields,
    provisionedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  console.log("User document keys:", Object.keys(userDoc));
  
  try {
    await base.collection("authorized_users").doc(uid).set(userDoc, { merge: true });
    console.log("Firestore document created successfully");
  } catch (firestoreError) {
    console.log("Error creating Firestore document:", firestoreError);
    throw firestoreError;
  }

  // maintain alias index
  console.log("Creating email alias...");
  try {
    await upsertAlias(emailLower, uid, emailLower);
    console.log("Email alias created successfully");
  } catch (aliasError) {
    console.log("Error creating alias:", aliasError);
    throw aliasError;
  }

  console.log("Function completed successfully, returning UID:", uid);
  return { uid, primaryEmail: emailLower };
});

// ===== Callable: update a user's login email in Auth + mirror to Firestore + aliases =====
exports.adminUpdateUserEmail = onCall(async (request) => {
  // require authenticated caller
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  // check if caller is admin by looking up their Firestore document
  const callerDoc = await base.collection("authorized_users").doc(request.auth.uid).get();
  if (!callerDoc.exists || !callerDoc.data()?.isAdmin) {
    throw new HttpsError("permission-denied", "Admin only.");
  }
  const { uid, newEmail, aliasEmails = [] } = request.data || {};
  if (!uid || !newEmail) {
    throw new HttpsError("invalid-argument", "uid and newEmail are required.");
  }
  const newLower = String(newEmail).toLowerCase();

  // ensure new email isn't used by another account
  try {
    const u = await admin.auth().getUserByEmail(newLower);
    if (u.uid !== uid) {
      throw new HttpsError("already-exists", "Email is used by another account.");
    }
  } catch {
    // ok if not found
  }

  // update Auth email
  await admin.auth().updateUser(uid, { email: newLower, emailVerified: false });

  // mirror to Firestore
  await base.collection("authorized_users").doc(uid).set(
    { primaryEmail: newLower, updatedAt: admin.firestore.FieldValue.serverTimestamp() },
    { merge: true }
  );

  // update alias index (new email + any provided historical aliases)
  const toIndex = new Set([newLower, ...aliasEmails.map(String).map(e => e.toLowerCase())]);
  await Promise.all([...toIndex].map(e => upsertAlias(e, uid, newLower)));

  await admin.auth().revokeRefreshTokens(uid);
  return { ok: true, uid, primaryEmail: newLower };
});

// ===== NFL Pool Thursday Reminder =====
exports.sendNFLPoolThursdayReminders = onSchedule(
  {
    schedule: "every thursday 09:00", // Runs every Thursday at 9:00 AM Pacific Time
    timeZone: "America/Los_Angeles",
    region: "us-west1",
    memory: "256MB",
    timeoutSeconds: 540,
    secrets: ["MAILGUN_API_KEY"],
  },
  async (_context) => {
    try {
      console.log("Starting sendNFLPoolThursdayReminders function");

      const nflPoolRef = admin
        .firestore()
        .collection("businesses")
        .doc("courthouse_club_fitness")
        .collection("nfl_pool")
        .doc("data");

      // Get active season
      const seasonsSnapshot = await nflPoolRef
        .collection("seasons")
        .where("isActive", "==", true)
        .limit(1)
        .get();

      if (seasonsSnapshot.empty) {
        console.log("No active NFL season found");
        return { status: "no_active_season" };
      }

      const activeSeason = seasonsSnapshot.docs[0];
      const seasonId = activeSeason.id;
      console.log(`Active season: ${seasonId}`);

      // Get active week
      const weeksSnapshot = await nflPoolRef
        .collection("weeks")
        .where("seasonId", "==", seasonId)
        .where("isActive", "==", true)
        .limit(1)
        .get();

      if (weeksSnapshot.empty) {
        console.log("No active week found for season");
        return { status: "no_active_week" };
      }

      const activeWeek = weeksSnapshot.docs[0];
      const weekId = activeWeek.id;
      const weekData = activeWeek.data();
      console.log(`Active week: ${weekData.displayName} (${weekId})`);

      // Get all games for the week
      const gamesSnapshot = await nflPoolRef
        .collection("games")
        .where("weekId", "==", weekId)
        .get();

      const totalGames = gamesSnapshot.size;
      console.log(`Total games this week: ${totalGames}`);

      // Get all active participants
      const participantsSnapshot = await nflPoolRef
        .collection("participants")
        .where("seasonId", "==", seasonId)
        .where("isActive", "==", true)
        .get();

      console.log(`Active participants: ${participantsSnapshot.size}`);

      // Format deadline
      const pickDeadline = weekData.pickDeadline.toDate();
      const formattedDeadline = pickDeadline.toLocaleString("en-US", {
        weekday: "long",
        month: "long",
        day: "numeric",
        hour: "numeric",
        minute: "2-digit",
        hour12: true,
        timeZone: "America/Los_Angeles",
      });

      let remindersSent = 0;
      let emailsSent = 0;

      // Check each participant's picks
      for (const participantDoc of participantsSnapshot.docs) {
        const participant = participantDoc.data();

        // Get participant's picks for this week
        const picksSnapshot = await nflPoolRef
          .collection("picks")
          .where("userId", "==", participant.userId)
          .where("weekId", "==", weekId)
          .get();

        const picksCount = picksSnapshot.size;
        const missingPicks = totalGames - picksCount;

        // Only send reminder if they have missing picks
        if (missingPicks > 0) {
          console.log(`Participant ${participant.displayName} has ${missingPicks} missing picks`);

          // Create notification in Firestore
          const notificationRef = admin
            .firestore()
            .collection("businesses")
            .doc("courthouse_club_fitness")
            .collection("notifications");

          await notificationRef.add({
            recipientId: participant.userId,
            message: `⏰ NFL Pool Reminder: You have ${missingPicks} pick${missingPicks === 1 ? "" : "s"} remaining for ${weekData.displayName}. Thursday Night Football starts tonight!`,
            type: "nfl_pool_reminder",
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
            read: false,
            data: {
              weekId: weekId,
              missingPicks: missingPicks,
              deadline: formattedDeadline,
            },
          });

          remindersSent++;

          // Send email reminder
          try {
            const emailSent = await sendNFLPoolThursdayEmail(
              participant.email,
              participant.displayName,
              weekData.displayName,
              missingPicks,
              formattedDeadline
            );
            if (emailSent) {
              emailsSent++;
              console.log(`✅ Email sent to ${participant.displayName}`);
            }
          } catch (emailError) {
            console.error(`Failed to send email to ${participant.displayName}:`, emailError);
          }
        }
      }

      console.log(`Successfully sent ${remindersSent} in-app notifications and ${emailsSent} email reminders`);
      return {
        status: "success",
        remindersSent: remindersSent,
        emailsSent: emailsSent,
        totalParticipants: participantsSnapshot.size,
      };
    } catch (error) {
      console.error("Error in sendNFLPoolThursdayReminders:", error);
      throw new Error(`Failed to send Thursday reminders: ${error.message}`);
    }
  }
);

// ===== NFL Pool New Week Notification =====
/**
 * Callable Cloud Function to send new week notification to all active participants
 * Called manually by admin when activating a new week
 */
exports.sendNFLPoolNewWeekNotification = onCall(
  {
    region: "us-west1",
    secrets: ["MAILGUN_API_KEY"],
  },
  async (request) => {
    try {
      console.log("Starting sendNFLPoolNewWeekNotification function");

      const { seasonId, weekId, testEmail } = request.data;

      if (!seasonId || !weekId) {
        throw new HttpsError(
          "invalid-argument",
          "seasonId and weekId are required"
        );
      }

      const nflPoolRef = admin
        .firestore()
        .collection("businesses")
        .doc("courthouse_club_fitness")
        .collection("nfl_pool")
        .doc("data");

      // Get week data
      const weekDoc = await nflPoolRef.collection("weeks").doc(weekId).get();
      if (!weekDoc.exists) {
        throw new HttpsError("not-found", `Week ${weekId} not found`);
      }
      const weekData = weekDoc.data();
      console.log(`Processing week: ${weekData.displayName}`);

      // Get all games for the week
      const gamesSnapshot = await nflPoolRef
        .collection("games")
        .where("weekId", "==", weekId)
        .get();
      const numberOfGames = gamesSnapshot.size;

      // Get top 3 participants for leaderboard
      const topThreeSnapshot = await nflPoolRef
        .collection("participants")
        .where("seasonId", "==", seasonId)
        .where("isActive", "==", true)
        .orderBy("totalScore", "desc")
        .limit(3)
        .get();

      const topThree = topThreeSnapshot.docs.map((doc) => {
        const data = doc.data();
        return {
          displayName: data.displayName,
          score: data.totalScore || 0,
        };
      });

      // Format deadline
      const pickDeadline = weekData.pickDeadline.toDate();
      const formattedDeadline = pickDeadline.toLocaleString("en-US", {
        weekday: "long",
        month: "long",
        day: "numeric",
        hour: "numeric",
        minute: "2-digit",
        hour12: true,
        timeZone: "America/Los_Angeles",
      });

      let emailsSent = 0;

      // If testEmail provided, only send to that email
      if (testEmail) {
        console.log(`Sending test email to ${testEmail}`);
        const emailSent = await sendNFLPoolNewWeekEmail(
          testEmail,
          weekData.displayName,
          numberOfGames,
          formattedDeadline,
          topThree
        );
        if (emailSent) {
          emailsSent = 1;
          console.log(`✅ Test email sent to ${testEmail}`);
        }
      } else {
        // Get all active participants
        const participantsSnapshot = await nflPoolRef
          .collection("participants")
          .where("seasonId", "==", seasonId)
          .where("isActive", "==", true)
          .get();

        console.log(`Sending to ${participantsSnapshot.size} participants`);

        // Send to all participants
        for (const participantDoc of participantsSnapshot.docs) {
          const participant = participantDoc.data();
          try {
            const emailSent = await sendNFLPoolNewWeekEmail(
              participant.email,
              weekData.displayName,
              numberOfGames,
              formattedDeadline,
              topThree
            );
            if (emailSent) {
              emailsSent++;
              console.log(`✅ Email sent to ${participant.displayName}`);
            }
          } catch (emailError) {
            console.error(
              `Failed to send email to ${participant.displayName}:`,
              emailError
            );
          }
        }
      }

      console.log(`Successfully sent ${emailsSent} new week notification emails`);
      return {
        status: "success",
        emailsSent: emailsSent,
      };
    } catch (error) {
      console.error("Error in sendNFLPoolNewWeekNotification:", error);
      throw new HttpsError(
        "internal",
        `Failed to send new week notifications: ${error.message}`
      );
    }
  }
);

// Helper function to send NFL Pool new week email via Mailgun
async function sendNFLPoolNewWeekEmail(toEmail, weekDisplayName, numberOfGames, pickDeadline, topThree) {
  const formData = require("form-data");
  const Mailgun = require("mailgun.js");

  const mailgun = new Mailgun(formData);
  const mg = mailgun.client({
    username: "api",
    key: process.env.MAILGUN_API_KEY,
  });

  // Build leaderboard HTML
  const buildLeaderboardEntries = () => {
    const trophies = ["🥇", "🥈", "🥉"];
    const rankClasses = ["rank-1", "rank-2", "rank-3"];

    let html = "";
    for (let i = 0; i < topThree.length && i < 3; i++) {
      const entry = topThree[i];
      const rank = i + 1;
      html += `
      <div class="leader-entry">
        <div class="leader-rank ${rankClasses[i]}">
          <span class="trophy">${trophies[i]}</span>
          #${rank}
        </div>
        <div class="leader-name">${entry.displayName}</div>
        <div class="leader-score">${entry.score} pts</div>
      </div>
      `;
    }
    return html;
  };

  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
      line-height: 1.6;
      color: #1a1a1a;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 32px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 18px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .cta-section {
      background: linear-gradient(135deg, #10b981 0%, #059669 100%);
      padding: 25px;
      border-radius: 8px;
      text-align: center;
      margin: 25px 0;
    }
    .cta-button {
      display: inline-block;
      padding: 15px 40px;
      background-color: white;
      color: #059669;
      text-decoration: none;
      border-radius: 8px;
      font-weight: 700;
      font-size: 18px;
      margin-top: 10px;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .info-box {
      background-color: #eff6ff;
      border-left: 4px solid #3b82f6;
      padding: 20px;
      margin: 20px 0;
      border-radius: 6px;
    }
    .info-box h3 {
      margin: 0 0 10px 0;
      color: #1e3a8a;
      font-size: 18px;
    }
    .info-box p {
      margin: 5px 0;
      color: #1e40af;
    }
    .leaderboard {
      background: linear-gradient(135deg, #fef3c7 0%, #fde68a 100%);
      padding: 25px;
      border-radius: 8px;
      margin: 25px 0;
    }
    .leaderboard h2 {
      margin: 0 0 20px 0;
      color: #92400e;
      text-align: center;
      font-size: 22px;
    }
    .leader-entry {
      display: flex;
      justify-content: space-between;
      align-items: center;
      background-color: white;
      padding: 15px 20px;
      margin: 10px 0;
      border-radius: 8px;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    }
    .leader-rank {
      font-size: 24px;
      font-weight: 700;
      color: #92400e;
      min-width: 40px;
    }
    .rank-1 { color: #d97706; }
    .rank-2 { color: #78716c; }
    .rank-3 { color: #cd7f32; }
    .leader-name {
      flex-grow: 1;
      font-size: 18px;
      font-weight: 600;
      color: #1a1a1a;
      margin: 0 15px;
    }
    .leader-score {
      font-size: 20px;
      font-weight: 700;
      color: #059669;
    }
    .trophy {
      font-size: 28px;
      margin-right: 10px;
    }
    .deadline-warning {
      background-color: #fef2f2;
      border-left: 4px solid #ef4444;
      padding: 15px;
      margin: 20px 0;
      border-radius: 6px;
    }
    .deadline-warning strong {
      color: #dc2626;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #e5e7eb;
      color: #6b7280;
      font-size: 14px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>🏈 ${weekDisplayName} is Live!</h1>
      <p>It's time to make your picks!</p>
    </div>

    <div class="content">
      <div class="info-box">
        <h3>📅 Week Details</h3>
        <p><strong>Games:</strong> ${numberOfGames} matchups this week</p>
        <p><strong>Deadline:</strong> ${pickDeadline}</p>
      </div>

      <div class="cta-section">
        <p style="color: white; font-size: 20px; font-weight: 600; margin: 0 0 10px 0;">
          Ready to dominate the competition?
        </p>
        <a href="https://employees.courthousefit.com/nfl-pool" class="cta-button">
          MAKE YOUR PICKS NOW
        </a>
      </div>

      ${topThree.length > 0 ? `
      <div class="leaderboard">
        <h2>🏆 Current Leaderboard</h2>
        ${buildLeaderboardEntries()}
      </div>
      ` : ""}

      <div class="deadline-warning">
        <strong>⏰ Don't Forget!</strong> All picks must be submitted before each matchup starts.
      </div>

      <p style="text-align: center; margin-top: 30px; color: #6b7280;">
        Good luck this week! 🍀
      </p>

      <div class="footer">
        <p>You're receiving this because you're a participant in the Courthouse NFL Pool.</p>
        <p style="margin-top: 10px; font-size: 12px; color: #9ca3af;">
          This is an automated email from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
  `;

  const trophies = ["🥇", "🥈", "🥉"];
  const buildTextLeaderboard = () => {
    let text = "";
    for (let i = 0; i < topThree.length && i < 3; i++) {
      const entry = topThree[i];
      const rank = i + 1;
      text += `${trophies[i]} #${rank} - ${entry.displayName}: ${entry.score} pts\n`;
    }
    return text;
  };

  const textBody = `
🏈 ${weekDisplayName.toUpperCase()} IS LIVE!

It's time to make your picks for this week's NFL games!

═══════════════════════════════════════════════════════
WEEK DETAILS
═══════════════════════════════════════════════════════

Games: ${numberOfGames} matchups this week
Pick Deadline: ${pickDeadline}

⏰ IMPORTANT: All picks must be submitted before ${pickDeadline}. Late picks will not be accepted!

${topThree.length > 0 ? `
═══════════════════════════════════════════════════════
🏆 CURRENT LEADERBOARD
═══════════════════════════════════════════════════════

${buildTextLeaderboard()}
` : ""}
═══════════════════════════════════════════════════════

Make your picks now: https://employees.courthousefit.com/nfl-pool

Good luck this week! 🍀

---
You're receiving this because you're a participant in the Courthouse NFL Pool.
This is an automated email from Courthouse Connect.
  `;

  try {
    await mg.messages.create("chconnect.app", {
      from: "Courthouse Connect <courtney@chconnect.app>",
      to: [toEmail],
      subject: `🏈 ${weekDisplayName} is Ready - Make Your Picks!`,
      html: htmlBody,
      text: textBody,
    });
    return true;
  } catch (error) {
    console.error("Mailgun error:", error);
    return false;
  }
}

// Helper function to send CPR registration confirmation email via Mailgun
async function sendCPRRegistrationEmail(toEmail, firstName, lastName, classDate, timeSlot, courseType, amountPaid, transactionId) {
  const formData = require("form-data");
  const Mailgun = require("mailgun.js");

  const mailgun = new Mailgun(formData);
  const mg = mailgun.client({
    username: "api",
    key: process.env.MAILGUN_API_KEY,
  });

  const courseTypeDisplay = courseType === "in-person" ? "In-Person Class" : "Online (Renewal)";
  const location = courseType === "in-person"
    ? "Courthouse Club Lancaster - 4132 Devonshire Ct. NE Salem, OR 97305"
    : "Skills Check: 451 Division St NE, Salem, OR 97301";

  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", "Roboto", "Helvetica Neue", Arial, sans-serif;
      line-height: 1.6;
      color: #333;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #dc2626 0%, #ef4444 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 28px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 16px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .confirmation-message {
      background: linear-gradient(135deg, #d1fae5 0%, #a7f3d0 100%);
      border-left: 6px solid #10b981;
      padding: 20px;
      margin: 20px 0;
      border-radius: 8px;
      text-align: center;
    }
    .confirmation-message h2 {
      margin: 0 0 10px 0;
      color: #065f46;
      font-size: 24px;
    }
    .confirmation-message p {
      margin: 0;
      color: #047857;
      font-size: 16px;
    }
    .section {
      background: #f8f9fa;
      border-left: 4px solid #dc2626;
      padding: 20px;
      margin: 20px 0;
      border-radius: 5px;
    }
    .section h3 {
      margin: 0 0 15px 0;
      font-size: 18px;
      color: #dc2626;
    }
    .info-row {
      margin: 12px 0;
      padding: 8px 0;
      border-bottom: 1px solid #dee2e6;
    }
    .info-row:last-child {
      border-bottom: none;
    }
    .info-label {
      font-weight: 600;
      color: #495057;
      margin-bottom: 5px;
      font-size: 14px;
    }
    .info-value {
      color: #212529;
      font-size: 16px;
    }
    .important-note {
      background-color: #fff3cd;
      border-left: 4px solid #ffc107;
      padding: 15px;
      margin: 20px 0;
      border-radius: 5px;
    }
    .important-note h4 {
      margin: 0 0 10px 0;
      color: #856404;
      font-size: 16px;
    }
    .important-note p {
      margin: 5px 0;
      color: #856404;
      font-size: 14px;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #dee2e6;
      color: #6c757d;
      font-size: 14px;
    }
    .checkmark {
      font-size: 48px;
      color: #10b981;
      margin-bottom: 10px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>✓ Registration Confirmed!</h1>
      <p>CPR Class Registration</p>
    </div>

    <div class="content">
      <div class="confirmation-message">
        <div class="checkmark">✓</div>
        <h2>You're All Set, ${firstName}!</h2>
        <p>Your CPR class registration has been confirmed and payment processed successfully.</p>
      </div>

      <p style="margin: 20px 0; font-size: 16px;">
        Thank you for registering for your CPR certification class. We look forward to seeing you!
      </p>

      <!-- Class Details Section -->
      <div class="section">
        <h3>📅 Class Details</h3>
        <div class="info-row">
          <div class="info-label">Course Type:</div>
          <div class="info-value">${courseTypeDisplay}</div>
        </div>
        <div class="info-row">
          <div class="info-label">Date:</div>
          <div class="info-value">${classDate}</div>
        </div>
        ${timeSlot ? `
        <div class="info-row">
          <div class="info-label">Time:</div>
          <div class="info-value">${timeSlot}</div>
        </div>
        ` : ""}
        <div class="info-row">
          <div class="info-label">Location:</div>
          <div class="info-value">${location}</div>
        </div>
      </div>

      <!-- Payment Details Section -->
      <div class="section">
        <h3>💳 Payment Confirmation</h3>
        <div class="info-row">
          <div class="info-label">Amount Paid:</div>
          <div class="info-value">$${amountPaid.toFixed(2)}</div>
        </div>
        <div class="info-row">
          <div class="info-label">Transaction ID:</div>
          <div class="info-value" style="font-family: "Courier New", monospace; font-size: 14px;">${transactionId}</div>
        </div>
        <div class="info-row">
          <div class="info-label">Payment Status:</div>
          <div class="info-value" style="color: #10b981; font-weight: 600;">✓ Paid in Full</div>
        </div>
      </div>

      ${courseType === "online-renewal" ? `
      <!-- No-Show Fee Warning for Online Renewal -->
      <div class="important-note">
        <h4>⚠️ Important Reminder</h4>
        <p><strong>There is a $15 no-show fee if you don't attend your scheduled skills check.</strong></p>
        <p>Please mark your calendar and plan to attend. If you need to reschedule, please contact us as soon as possible.</p>
      </div>
      ` : ""}

      <!-- What to Bring Section -->
      <div class="section">
        <h3>📝 What to Bring</h3>
        <ul style="margin: 10px 0; padding-left: 20px; color: #212529;">
          <li>Photo ID</li>
          <li>Comfortable clothing for hands-on practice</li>
          ${courseType === "online-renewal" ? "<li>Proof of completion of online coursework (if applicable)</li>" : ""}
        </ul>
      </div>

      <div class="important-note" style="background-color: #e7f3ff; border-left-color: #3b82f6;">
        <h4 style="color: #1e3a8a;">Questions or Need to Reschedule?</h4>
        <p style="color: #1e40af;">Please contact hr@courthousefit.com</p>
      </div>

      <div class="footer">
        <p style="font-size: 16px; color: #dc2626; font-weight: 600; margin-bottom: 15px;">
          See you in class!
        </p>
        <p>This confirmation has been sent to ${toEmail}</p>
        <p style="margin-top: 20px; font-size: 12px; color: #adb5bd;">
          This is an automated confirmation email from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
  `;

  const textBody = `
✓ CPR CLASS REGISTRATION CONFIRMED

Hello ${firstName},

Your CPR class registration has been confirmed and payment processed successfully!

═══════════════════════════════════════════════════════
📅 CLASS DETAILS
═══════════════════════════════════════════════════════

Course Type: ${courseTypeDisplay}
Date: ${classDate}
${timeSlot ? `Time: ${timeSlot}` : ""}
Location: ${location}

═══════════════════════════════════════════════════════
💳 PAYMENT CONFIRMATION
═══════════════════════════════════════════════════════

Amount Paid: $${amountPaid.toFixed(2)}
Transaction ID: ${transactionId}
Payment Status: ✓ Paid in Full

${courseType === "online-renewal" ? `
═══════════════════════════════════════════════════════
⚠️ IMPORTANT REMINDER
═══════════════════════════════════════════════════════

There is a $15 no-show fee if you don't attend your scheduled skills check.
Please mark your calendar and plan to attend.
` : ""}

═══════════════════════════════════════════════════════
📝 WHAT TO BRING
═══════════════════════════════════════════════════════

• Photo ID
• Comfortable clothing for hands-on practice
${courseType === "online-renewal" ? "• Proof of completion of online coursework (if applicable)" : ""}

═══════════════════════════════════════════════════════

Questions or need to reschedule?
Please contact us at the club or reach out to your manager for assistance.

See you in class!

---
This confirmation has been sent to ${toEmail}
This is an automated confirmation email from Courthouse Connect.
  `;

  try {
    await mg.messages.create("chconnect.app", {
      from: "Courthouse Connect <courtney@chconnect.app>",
      to: [toEmail],
      subject: `✓ CPR Class Registration Confirmed - ${classDate}`,
      html: htmlBody,
      text: textBody,
    });
    console.log(`✅ CPR registration confirmation email sent to ${toEmail}`);
    return true;
  } catch (error) {
    console.error(`❌ Failed to send CPR confirmation email to ${toEmail}:`, error);
    return false;
  }
}

/**
 * Callable Cloud Function to send welcome email to new employees
 * Uses Firebase secrets for secure Mailgun API key
 */
exports.sendWelcomeEmail = onCall(
  {
    region: "us-west1",
    secrets: ["MAILGUN_API_KEY"],
  },
  async (request) => {
    try {
      // Validate input data
      const { firstName, lastName, email, includeCPR = true } = request.data;

      if (!firstName || !lastName || !email) {
        throw new HttpsError(
          "invalid-argument",
          "Missing required fields: firstName, lastName, or email"
        );
      }

      console.log(`📧 Sending welcome email to ${email}`);
      console.log(`  - Name: ${firstName} ${lastName}`);
      console.log(`  - Include CPR: ${includeCPR}`);

      // Send the welcome email
      const emailSent = await sendWelcomeEmployeeEmail(
        email,
        firstName,
        lastName,
        includeCPR
      );

      if (emailSent) {
        console.log(`✅ Welcome email sent successfully to ${email}`);
        return {
          success: true,
          message: "Welcome email sent successfully",
        };
      } else {
        throw new HttpsError(
          "internal",
          "Failed to send welcome email"
        );
      }
    } catch (error) {
      console.error("❌ Error in sendWelcomeEmail:", error);
      throw new HttpsError(
        "internal",
        `Failed to send welcome email: ${error.message}`
      );
    }
  }
);

// Helper function to send welcome email to new employees via Mailgun
async function sendWelcomeEmployeeEmail(toEmail, firstName, lastName, includeCPR = true) {
  const formData = require("form-data");
  const Mailgun = require("mailgun.js");

  const mailgun = new Mailgun(formData);
  const mg = mailgun.client({
    username: "api",
    key: process.env.MAILGUN_API_KEY,
  });

  // Determine if using Gmail/Courthouse email
  const isGmail = toEmail.endsWith("@gmail.com") || toEmail.endsWith("@courthousefit.com");

  // CPR section HTML (conditional)
  const cprSectionHtml = includeCPR ? `
      <!-- CPR Training Section -->
      <div class="cpr-section">
        <h3 style="margin-top: 0; color: #856404;">📋 Required: New Employee CPR Class</h3>
        <p style="color: #856404; margin-bottom: 10px;">
          You will need to complete the new employee CPR class. Please register using the link below:
        </p>
        <a href="https://employees.courthousefit.com/emp-forms/cpr/" class="button">Register for CPR Class</a>
      </div>
  ` : "";

  const cprSectionText = includeCPR ? `

═══════════════════════════════════════════════════════
REQUIRED: NEW EMPLOYEE CPR CLASS
═══════════════════════════════════════════════════════

You will need to complete the new employee CPR class. Please register here:
https://employees.courthousefit.com/emp-forms/cpr/

═══════════════════════════════════════════════════════
` : "";

  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
      line-height: 1.6;
      color: #333;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #2c5f8d 0%, #1e4166 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 28px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 16px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .welcome-message {
      font-size: 18px;
      color: #2c5f8d;
      margin-bottom: 20px;
    }
    .section {
      background: #f8f9fa;
      border-left: 4px solid #2c5f8d;
      padding: 20px;
      margin: 20px 0;
      border-radius: 5px;
    }
    .section h2 {
      margin: 0 0 15px 0;
      font-size: 20px;
      color: #2c5f8d;
      display: flex;
      align-items: center;
    }
    .section h2::before {
      content: "→";
      margin-right: 10px;
      font-weight: bold;
    }
    .info-row {
      margin: 10px 0;
      padding: 8px 0;
    }
    .info-label {
      font-weight: 600;
      color: #495057;
      margin-bottom: 5px;
    }
    .info-value {
      color: #212529;
      background-color: #ffffff;
      padding: 8px 12px;
      border-radius: 4px;
      font-family: 'Courier New', monospace;
      border: 1px solid #dee2e6;
    }
    .important-note {
      background-color: #e7f3ff;
      padding: 15px;
      border-radius: 5px;
      border-left: 4px solid #0066cc;
      margin: 20px 0;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #dee2e6;
      color: #6c757d;
      font-size: 14px;
    }
    .button {
      display: inline-block;
      padding: 12px 24px;
      background-color: #2c5f8d;
      color: white;
      text-decoration: none;
      border-radius: 6px;
      font-weight: 600;
      margin: 10px 0;
    }
    .button:hover {
      background-color: #1e4166;
    }
    .cpr-section {
      background-color: #fff3cd;
      border-left: 4px solid #ffc107;
      padding: 15px;
      margin: 20px 0;
      border-radius: 5px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>🏋️ Welcome to Courthouse!</h1>
      <p>We're excited to have you on our team, ${firstName}!</p>
    </div>

    <div class="content">
      <div class="welcome-message">
        <strong>Hello ${firstName},</strong>
      </div>

      <p>Welcome to the Courthouse family! Below is your login information for the software systems you'll be using at Courthouse.</p>

      <!-- MotionVibe Section -->
      <div class="section">
        <h2>MotionVibe</h2>
        <div class="info-row">
          <div class="info-label">Website:</div>
          <div class="info-value"><a href="https://www.motionvibe.com/login" style="color: #2c5f8d; text-decoration: none;">www.motionvibe.com/login</a></div>
        </div>
        <div class="info-row">
          <div class="info-label">Username:</div>
          <div class="info-value">${toEmail}</div>
        </div>
        <div class="info-row">
          <div class="info-label">Password:</div>
          <div class="info-value">1234</div>
        </div>
        <p style="margin-top: 15px; color: #495057; font-size: 14px;">
          <strong>What it's for:</strong> This is where you will pick up sub shifts and sub out shifts you cannot work to get coverage.
        </p>
      </div>

      <!-- Membership Section -->
      <div class="section">
        <h2>Membership (Trainerize)</h2>
        <div class="important-note">
          <strong>📧 Check your email (including spam folder)</strong><br>
          You should have received an email from Trainerize with setup instructions.
        </div>
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>Setup steps:</strong>
        </p>
        <ol style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Find the Trainerize email and follow the setup instructions</li>
          <li>Download the membership app</li>
          <li>Set up your login credentials</li>
        </ol>
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>What it's for:</strong>
        </p>
        <ul style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Your barcode for scanning into the gates</li>
          <li>Charging coffeebar drinks or items to your account (add billing in the app)</li>
        </ul>
      </div>

      <!-- Courthouse Connect Section -->
      <div class="section">
        <h2>Courthouse Connect</h2>
        <div class="info-row">
          <div class="info-label">Website:</div>
          <div class="info-value"><a href="https://employees.courthousefit.com" style="color: #2c5f8d; text-decoration: none;">employees.courthousefit.com</a></div>
        </div>
        ${isGmail ? `
        <div class="info-row">
          <div class="info-label">Login Method:</div>
          <div class="info-value">Click "Sign In With Google"</div>
        </div>
        <div class="info-row">
          <div class="info-label">Account:</div>
          <div class="info-value">Use your personal Gmail account and password</div>
        </div>
        ` : `
        <div class="info-row">
          <div class="info-label">Email:</div>
          <div class="info-value">${toEmail}</div>
        </div>
        <div class="info-row">
          <div class="info-label">Temporary Password:</div>
          <div class="info-value">CourthouseConnect1977!</div>
        </div>
        <div class="important-note" style="margin-top: 15px;">
          <strong>⚠️ Important:</strong> You will be prompted to change your password on first login.
        </div>
        `}
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>What it's for:</strong>
        </p>
        <ul style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Employee forms (uniform, CPR, benefits, etc.)</li>
          <li>Company news and updates</li>
          <li>Resources and information</li>
        </ul>
      </div>

      ${cprSectionHtml}

      <div class="footer">
        <p style="font-size: 16px; color: #2c5f8d; font-weight: 600; margin-bottom: 15px;">
          Questions or need help?
        </p>
        <p>Please don't hesitate to reach out to your manager or the HR team.</p>
        <p style="margin-top: 20px; font-size: 12px; color: #adb5bd;">
          This is an automated welcome email from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
  `;

  const textBody = `
WELCOME TO COURTHOUSE!

Hello ${firstName},

Welcome to the Courthouse family! Below is your login information for the software systems you'll be using at Courthouse.

═══════════════════════════════════════════════════════
MOTIONVIBE
═══════════════════════════════════════════════════════

Website: www.motionvibe.com/login
Username: ${toEmail}
Password: 1234

What it's for: This is where you will pick up sub shifts and sub out shifts you cannot work to get coverage.

═══════════════════════════════════════════════════════
MEMBERSHIP (TRAINERIZE)
═══════════════════════════════════════════════════════

CHECK YOUR EMAIL (including spam folder) - You should have received an email from Trainerize with setup instructions.

Setup steps:
1. Find the Trainerize email and follow the setup instructions
2. Download the membership app
3. Set up your login credentials

What it's for:
- Your barcode for scanning into the gates
- Charging coffeebar drinks or items to your account (add billing in the app)

═══════════════════════════════════════════════════════
COURTHOUSE CONNECT
═══════════════════════════════════════════════════════

Website: employees.courthousefit.com
${isGmail ? `
Login Method: Click "Sign In With Google"
Account: Use your personal Gmail account and password
` : `
Email: ${toEmail}
Temporary Password: CourthouseConnect1977!

⚠️ IMPORTANT: You will be prompted to change your password on first login.
`}
What it's for:
- Employee forms (uniform, CPR, benefits, etc.)
- Company news and updates
- Resources and information
${cprSectionText}

═══════════════════════════════════════════════════════

Questions or need help?
Please don't hesitate to reach out to your manager or the HR team.

---
This is an automated welcome email from Courthouse Connect.
  `;

  try {
    await mg.messages.create("chconnect.app", {
      from: "Courthouse Connect <courtney@chconnect.app>",
      to: [toEmail],
      subject: "Welcome to Courthouse Connect - Your Login Information",
      html: htmlBody,
      text: textBody,
    });
    console.log(`✅ Welcome email sent to ${toEmail}`);
    return true;
  } catch (error) {
    console.error(`❌ Failed to send welcome email to ${toEmail}:`, error);
    return false;
  }
}

// Helper function to send NFL Pool Thursday reminder email via Mailgun
async function sendNFLPoolThursdayEmail(toEmail, participantName, weekDisplayName, missingPicks, pickDeadline) {
  const formData = require("form-data");
  const Mailgun = require("mailgun.js");

  const mailgun = new Mailgun(formData);
  const mg = mailgun.client({
    username: "api",
    key: process.env.MAILGUN_API_KEY,
  });

  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
      line-height: 1.6;
      color: #1a1a1a;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #dc2626 0%, #ef4444 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 32px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 18px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .greeting {
      font-size: 18px;
      color: #1a1a1a;
      margin-bottom: 20px;
    }
    .alert-box {
      background: linear-gradient(135deg, #fef2f2 0%, #fee2e2 100%);
      border-left: 6px solid #dc2626;
      padding: 25px;
      margin: 25px 0;
      border-radius: 8px;
    }
    .alert-box h2 {
      margin: 0 0 15px 0;
      color: #dc2626;
      font-size: 24px;
    }
    .alert-box .picks-count {
      font-size: 48px;
      font-weight: 700;
      color: #dc2626;
      text-align: center;
      margin: 20px 0;
    }
    .alert-box p {
      color: #991b1b;
      font-size: 16px;
      margin: 10px 0;
    }
    .cta-section {
      background: linear-gradient(135deg, #10b981 0%, #059669 100%);
      padding: 30px;
      border-radius: 8px;
      text-align: center;
      margin: 25px 0;
    }
    .cta-section p {
      color: white;
      font-size: 18px;
      font-weight: 600;
      margin: 0 0 15px 0;
    }
    .cta-button {
      display: inline-block;
      padding: 16px 45px;
      background-color: white;
      color: #059669;
      text-decoration: none;
      border-radius: 8px;
      font-weight: 700;
      font-size: 18px;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .deadline-warning {
      background-color: #fef3c7;
      border: 2px solid #f59e0b;
      padding: 20px;
      margin: 25px 0;
      border-radius: 8px;
      text-align: center;
    }
    .deadline-warning .clock {
      font-size: 48px;
      margin-bottom: 10px;
    }
    .deadline-warning strong {
      color: #92400e;
      font-size: 20px;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #e5e7eb;
      color: #6b7280;
      font-size: 14px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>⏰ Don't Forget Your Picks!</h1>
      <p>Thursday Night Football kicks off tonight!</p>
    </div>
    <div class="content">
      <div class="greeting">
        <strong>Hey ${participantName},</strong>
      </div>
      <p>This is a friendly reminder that the first game of ${weekDisplayName} starts <strong>tonight</strong>!</p>
      <div class="alert-box">
        <h2>⚠️ Picks Status</h2>
        <div class="picks-count">${missingPicks}</div>
        <p style="text-align: center; font-size: 18px;">
          <strong>Pick${missingPicks === 1 ? "" : "s"} Still Missing</strong>
        </p>
        <p style="text-align: center; margin-top: 20px;">
          Don't miss out on potential points! Complete your picks before the deadline.
        </p>
      </div>
      <div class="cta-section">
        <p>Submit your picks now before it's too late!</p>
        <a href="https://employees.courthousefit.com/nfl-pool" class="cta-button">
          COMPLETE MY PICKS
        </a>
      </div>
      <div class="deadline-warning">
        <div class="clock">⏰</div>
        <strong>Deadline: ${pickDeadline}</strong>
        <p style="color: #92400e; margin: 10px 0 0 0;">
          Any games that have already started cannot be picked!
        </p>
      </div>
      <p style="text-align: center; margin-top: 30px; color: #6b7280;">
        Good luck this week! 🏈
      </p>
      <div class="footer">
        <p>You're receiving this reminder because you have incomplete picks for ${weekDisplayName}.</p>
        <p style="margin-top: 10px; font-size: 12px; color: #9ca3af;">
          This is an automated reminder from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
  `;

  const textBody = `
⏰ DON'T FORGET YOUR PICKS!

Thursday Night Football kicks off tonight!

Hey ${participantName},

This is a friendly reminder that the first game of ${weekDisplayName} starts TONIGHT!

═══════════════════════════════════════════════════════
⚠️ PICKS STATUS
═══════════════════════════════════════════════════════

${missingPicks} PICK${missingPicks === 1 ? "" : "S"} STILL MISSING

Don't miss out on potential points! Complete your picks before the deadline.

═══════════════════════════════════════════════════════
⏰ DEADLINE
═══════════════════════════════════════════════════════

${pickDeadline}

Any games that have already started cannot be picked!

═══════════════════════════════════════════════════════

Complete your picks now: https://employees.courthousefit.com/nfl-pool

Good luck this week! 🏈

---
You're receiving this reminder because you have incomplete picks for ${weekDisplayName}.
This is an automated reminder from Courthouse Connect.
  `;

  try {
    await mg.messages.create("chconnect.app", {
      from: "Courthouse Connect <courtney@chconnect.app>",
      to: [toEmail],
      subject: `⏰ Reminder: You Have ${missingPicks} Picks Remaining!`,
      html: htmlBody,
      text: textBody,
    });
    return true;
  } catch (error) {
    console.error("Mailgun error:", error);
    return false;
  }
}

// ===== AUTHORIZE.NET PAYMENT PROCESSING =====
//
// SETUP INSTRUCTIONS (using Firebase Secrets - replaces deprecated functions.config()):
// 1. Install Authorize.net SDK: npm install authorizenet
// 2. Set Firebase Secrets:
//    firebase functions:secrets:set AUTHORIZENET_API_LOGIN_ID
//    (enter: 8L7w5VBqnxx)
//    firebase functions:secrets:set AUTHORIZENET_TRANSACTION_KEY
//    (enter your transaction key)
//    firebase functions:secrets:set AUTHORIZENET_ENVIRONMENT
//    (enter: sandbox or production)
// 3. Deploy: firebase deploy --only functions --force
//
// When ready for production:
// 1. Generate new Transaction Key from Authorize.net dashboard
// 2. Update environment: firebase functions:secrets:set AUTHORIZENET_ENVIRONMENT (enter: production)
// 3. Update transactionkey: firebase functions:secrets:set AUTHORIZENET_TRANSACTION_KEY
// 4. Redeploy: firebase deploy --only functions --force

/**
 * Process payment through Authorize.net
 *
 * @param {Object} data - Payment request data
 * @param {number} data.amount - Payment amount
 * @param {string} data.cardNumber - Credit card number
 * @param {string} data.expirationMonth - 2-digit month
 * @param {string} data.expirationYear - 4-digit year
 * @param {string} data.cvv - Card security code
 * @param {string} data.cardholderName - Name on card
 * @param {Object} data.billingAddress - Billing address
 * @param {string} data.description - Transaction description
 * @param {Object} data.metadata - Additional metadata
 *
 * @returns {Object} Payment response
 */
exports.processAuthorizeNetPayment = onCall(
  {
    cors: [
      "http://localhost:5000",
      "http://localhost:8080",
      "https://courthouse-connect.web.app",
      "https://courthouse-connect.firebaseapp.com",
      "https://employees.courthousefit.com",
    ],
    region: "us-west1",
    timeoutSeconds: 120,
    memory: "512MiB",
    secrets: [
      "AUTHORIZENET_API_LOGIN_ID",
      "AUTHORIZENET_TRANSACTION_KEY",
      "AUTHORIZENET_ENVIRONMENT",
    ],
  },
  async (request) => {
    console.log("=== PAYMENT PROCESSING STARTED ===");
    console.log("Timestamp:", new Date().toISOString());
    console.log("Request auth UID:", request.auth?.uid);

  // Verify authenticated user
  if (!request.auth) {
    console.error("❌ Authentication failed - no auth context");
    throw new HttpsError(
      "unauthenticated",
      "User must be authenticated to process payments"
    );
  }

  const data = request.data;
  console.log("Request data keys:", Object.keys(data));

  // Validate required fields
  const requiredFields = ["amount", "cardNumber", "expirationMonth", "expirationYear", "cvv", "cardholderName", "billingAddress"];
  for (const field of requiredFields) {
    if (!data[field]) {
      console.error(`❌ Missing required field: ${field}`);
      throw new HttpsError(
        "invalid-argument",
        `Missing required field: ${field}`
      );
    }
  }
  console.log("✅ All required fields present");

  // Get credentials from environment variables (Firebase Secrets)
  const apiLoginId = process.env.AUTHORIZENET_API_LOGIN_ID;
  const transactionKey = process.env.AUTHORIZENET_TRANSACTION_KEY;
  const environment = process.env.AUTHORIZENET_ENVIRONMENT || "sandbox";

  console.log("Environment variables check:");
  console.log("  - API_LOGIN_ID exists:", !!apiLoginId);
  console.log("  - TRANSACTION_KEY exists:", !!transactionKey);
  console.log("  - ENVIRONMENT:", environment);

  if (!apiLoginId || !transactionKey) {
    console.error("❌ Authorize.net credentials not configured");
    throw new HttpsError(
      "failed-precondition",
      "Payment processor not configured. Please contact support."
    );
  }

  console.log("Processing payment for user:", request.auth.uid);
  console.log("Amount:", data.amount);
  console.log("Environment:", environment);
  console.log("Description:", data.description);
  console.log("Card last 4:", data.cardNumber.slice(-4));

  try {
    const axios = require("axios");

    // Determine endpoint
    const endpoint = environment === "production"
      ? "https://api.authorize.net/xml/v1/request.api"
      : "https://apitest.authorize.net/xml/v1/request.api";

    console.log("🔧 Using endpoint:", endpoint);

    // Split cardholder name
    const nameParts = data.cardholderName.split(" ");
    const firstName = nameParts[0] || "";
    const lastName = nameParts.slice(1).join(" ") || "";

    // Determine card type from first digit
    let cardType = "unknown";
    const firstDigit = data.cardNumber.charAt(0);
    if (firstDigit === "4") cardType = "visa";
    else if (firstDigit === "5") cardType = "mastercard";
    else if (firstDigit === "3") cardType = "amex";
    else if (firstDigit === "6") cardType = "discover";

    // Build Authorize.net API request body
    // Note: Element order matters for Authorize.net API validation
    const transactionRequest = {
      transactionType: "authCaptureTransaction",
      amount: data.amount.toString(),
      payment: {
        creditCard: {
          cardNumber: data.cardNumber,
          expirationDate: data.expirationMonth + data.expirationYear,
          cardCode: data.cvv,
        },
      },
    };

    // Add order description before billTo (element order matters!)
    if (data.description) {
      transactionRequest.order = {
        description: data.description,
      };
    }

    // Add billTo after order
    transactionRequest.billTo = {
      firstName: firstName,
      lastName: lastName,
      address: data.billingAddress.street,
      city: data.billingAddress.city,
      state: data.billingAddress.state,
      zip: data.billingAddress.zipCode,
      country: data.billingAddress.country || "US",
    };

    const requestBody = {
      createTransactionRequest: {
        merchantAuthentication: {
          name: apiLoginId,
          transactionKey: transactionKey,
        },
        transactionRequest: transactionRequest,
      },
    };

    console.log("📝 Request body prepared");
    console.log("🚀 Sending request to Authorize.net...");

    // Make the API request
    const response = await axios.post(endpoint, requestBody, {
      headers: {
        "Content-Type": "application/json",
      },
      timeout: 30000, // 30 second timeout for the HTTP request
    });

    console.log("📨 Received response from Authorize.net");
    console.log("Response status:", response.status);

    const apiResponse = response.data;

    // Check if request was successful
    if (apiResponse.messages?.resultCode === "Ok") {
      const transactionResponse = apiResponse.transactionResponse;

      if (transactionResponse?.responseCode === "1") {
        // Transaction approved
        console.log("✅ Payment successful!");
        console.log("  - Transaction ID:", transactionResponse.transId);
        console.log("  - Auth Code:", transactionResponse.authCode);

        return {
          success: true,
          transactionId: transactionResponse.transId,
          authCode: transactionResponse.authCode,
          message: "Payment processed successfully",
          timestamp: new Date().toISOString(),
          amount: data.amount,
          last4: data.cardNumber.slice(-4),
          cardType: cardType,
        };
      } else {
        // Transaction declined or error
        const errorCode = transactionResponse?.errors?.[0]?.errorCode || "unknown";
        const errorMessage = transactionResponse?.errors?.[0]?.errorText || "Transaction declined";

        console.error("❌ Transaction declined:", errorCode, errorMessage);

        return {
          success: false,
          message: errorMessage,
          errorCode: errorCode,
          timestamp: new Date().toISOString(),
        };
      }
    } else {
      // API-level error
      const errorMessage = apiResponse.messages?.message?.[0]?.text || "Transaction failed";
      const errorCode = apiResponse.messages?.message?.[0]?.code || "unknown";

      console.error("❌ API error:", errorCode, errorMessage);

      return {
        success: false,
        message: errorMessage,
        errorCode: errorCode,
        timestamp: new Date().toISOString(),
      };
    }
  } catch (error) {
    console.error("Payment processing error:", error);
    throw new HttpsError(
      "internal",
      `Payment processing failed: ${error.message}`
    );
  }
});

// Helper function to send CPR instructor notification email via Mailgun
async function sendCPRInstructorNotification(registration, formattedDate) {
  const formData = require("form-data");
  const Mailgun = require("mailgun.js");

  const mailgun = new Mailgun(formData);
  const mg = mailgun.client({
    username: "api",
    key: process.env.MAILGUN_API_KEY,
  });

  const courseTypeDisplay = registration.courseType === "in-person" ? "In-Person Class" : "Online (Renewal)";
  const location = registration.courseType === "in-person"
    ? "Courthouse Club Lancaster - 4132 Devonshire Ct. NE Salem, OR 97305"
    : "Skills Check: 451 Division St NE, Salem, OR 97301";

  // Instructor team recipients
  const instructorEmails = [
        "stringnamematt@gmail.com"
//    "jenlynn76@comcast.net",
//    "jacquee@courthousefit.com",
//    "smeadvicki@gmail.com"
  ];

  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", "Roboto", "Helvetica Neue", Arial, sans-serif;
      line-height: 1.6;
      color: #333;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #2563eb 0%, #3b82f6 100%);
      color: white;
      padding: 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 24px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 14px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .section {
      background: #f8f9fa;
      border-left: 4px solid #2563eb;
      padding: 20px;
      margin: 20px 0;
      border-radius: 5px;
    }
    .section h3 {
      margin: 0 0 15px 0;
      font-size: 16px;
      color: #2563eb;
    }
    .info-row {
      margin: 8px 0;
      padding: 6px 0;
      border-bottom: 1px solid #dee2e6;
    }
    .info-row:last-child {
      border-bottom: none;
    }
    .info-label {
      font-weight: 600;
      color: #495057;
      font-size: 13px;
      display: inline-block;
      min-width: 140px;
    }
    .info-value {
      color: #212529;
      font-size: 14px;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #dee2e6;
      color: #6c757d;
      font-size: 12px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>📋 New CPR Registration</h1>
      <p>Enrollment Notification for Instructors</p>
    </div>

    <div class="content">
      <p style="margin: 0 0 20px 0; font-size: 14px;">
        A new student has registered for an upcoming CPR class. Details below:
      </p>

      <!-- Student Information -->
      <div class="section">
        <h3>👤 Student Information</h3>
        <div class="info-row">
          <span class="info-label">Name:</span>
          <span class="info-value">${registration.firstName} ${registration.lastName}</span>
        </div>
        <div class="info-row">
          <span class="info-label">Email:</span>
          <span class="info-value">${registration.email}</span>
        </div>
        <div class="info-row">
          <span class="info-label">Phone:</span>
          <span class="info-value">${registration.phone || "Not provided"}</span>
        </div>
      </div>

      <!-- Class Details -->
      <div class="section">
        <h3>📅 Class Information</h3>
        <div class="info-row">
          <span class="info-label">Course Type:</span>
          <span class="info-value">${courseTypeDisplay}</span>
        </div>
        <div class="info-row">
          <span class="info-label">Date:</span>
          <span class="info-value">${formattedDate}</span>
        </div>
        ${registration.timeSlot ? `
        <div class="info-row">
          <span class="info-label">Time:</span>
          <span class="info-value">${registration.timeSlot}</span>
        </div>
        ` : ""}
        <div class="info-row">
          <span class="info-label">Location:</span>
          <span class="info-value">${location}</span>
        </div>
      </div>

      <!-- Payment Details -->
      <div class="section">
        <h3>💳 Payment Information</h3>
        <div class="info-row">
          <span class="info-label">Amount Paid:</span>
          <span class="info-value">$${registration.amountPaid.toFixed(2)}</span>
        </div>
        <div class="info-row">
          <span class="info-label">Payment Status:</span>
          <span class="info-value" style="color: #10b981; font-weight: 600;">✓ Paid in Full</span>
        </div>
        <div class="info-row">
          <span class="info-label">Transaction ID:</span>
          <span class="info-value" style="font-family: monospace; font-size: 12px;">${registration.transactionId}</span>
        </div>
        ${registration.cardType ? `
        <div class="info-row">
          <span class="info-label">Card Type:</span>
          <span class="info-value">${registration.cardType.charAt(0).toUpperCase() + registration.cardType.slice(1)} ****${registration.last4}</span>
        </div>
        ` : ""}
      </div>

      ${registration.courseType === "online-renewal" ? `
      <div style="background-color: #fff3cd; border-left: 4px solid #ffc107; padding: 15px; margin: 20px 0; border-radius: 5px;">
        <p style="margin: 0; color: #856404; font-size: 13px;">
          <strong>⚠️ Note:</strong> This student acknowledged the $15 no-show fee policy for skills check attendance.
        </p>
      </div>
      ` : ""}

      <div class="footer">
        <p style="font-size: 13px; color: #6c757d; margin-bottom: 10px;">
          Student confirmation email has been sent to ${registration.email}
        </p>
        <p style="font-size: 11px; color: #adb5bd;">
          This is an automated notification from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
  `;

  const textBody = `
📋 NEW CPR REGISTRATION - INSTRUCTOR NOTIFICATION

A new student has registered for an upcoming CPR class.

═══════════════════════════════════════════════════════
👤 STUDENT INFORMATION
═══════════════════════════════════════════════════════

Name: ${registration.firstName} ${registration.lastName}
Email: ${registration.email}
Phone: ${registration.phone || "Not provided"}

═══════════════════════════════════════════════════════
📅 CLASS INFORMATION
═══════════════════════════════════════════════════════

Course Type: ${courseTypeDisplay}
Date: ${formattedDate}
${registration.timeSlot ? `Time: ${registration.timeSlot}` : ""}
Location: ${location}

═══════════════════════════════════════════════════════
💳 PAYMENT INFORMATION
═══════════════════════════════════════════════════════

Amount Paid: $${registration.amountPaid.toFixed(2)}
Payment Status: ✓ Paid in Full
Transaction ID: ${registration.transactionId}
${registration.cardType ? `Card Type: ${registration.cardType.charAt(0).toUpperCase() + registration.cardType.slice(1)} ****${registration.last4}` : ""}

${registration.courseType === "online-renewal" ? `
⚠️ NOTE: This student acknowledged the $15 no-show fee policy for skills check attendance.
` : ""}

═══════════════════════════════════════════════════════

Student confirmation email has been sent to ${registration.email}

---
This is an automated notification from Courthouse Connect.
  `;

  try {
    await mg.messages.create("chconnect.app", {
      from: "Courthouse Connect <cpr@chconnect.app>",
      to: instructorEmails,
      subject: `New CPR Registration: ${registration.firstName} ${registration.lastName} - ${formattedDate}`,
      html: htmlBody,
      text: textBody,
    });
    console.log(`✅ CPR instructor notification sent to: ${instructorEmails.join(", ")}`);
    return true;
  } catch (error) {
    console.error(`❌ Failed to send CPR instructor notification:`, error);
    return false;
  }
}

// ===== CPR REGISTRATION EMAIL TRIGGER =====
/**
 * Automatically send confirmation email when a CPR registration is created
 */
exports.sendCPRConfirmationOnRegistration = onDocumentCreated(
  {
    document: "businesses/courthouse_club_fitness/cpr_registrations/{registrationId}",
    region: "us-west1",
    secrets: ["MAILGUN_API_KEY"],
  },
  async (event) => {
    try {
      const registration = event.data.data();
      console.log(`📧 New CPR registration created: ${event.params.registrationId}`);
      console.log(`  - Email: ${registration.email}`);
      console.log(`  - Class Date: ${registration.classDate?.toDate()}`);

      // Format the class date
      const classDate = registration.classDate?.toDate();
      const formattedDate = classDate ? classDate.toLocaleDateString("en-US", {
        weekday: "long",
        year: "numeric",
        month: "long",
        day: "numeric",
        timeZone: "America/Los_Angeles",
      }) : "Date TBD";

      // Send the student confirmation email
      const studentEmailSent = await sendCPRRegistrationEmail(
        registration.email,
        registration.firstName,
        registration.lastName,
        formattedDate,
        registration.timeSlot || null,
        registration.courseType,
        registration.amountPaid,
        registration.transactionId
      );

      if (studentEmailSent) {
        console.log(`✅ Student confirmation email sent to ${registration.email}`);
      } else {
        console.error(`❌ Failed to send student confirmation email to ${registration.email}`);
      }

      // Send the instructor notification email
      const instructorEmailSent = await sendCPRInstructorNotification(
        registration,
        formattedDate
      );

      if (instructorEmailSent) {
        console.log(`✅ Instructor notification email sent`);
      } else {
        console.error(`❌ Failed to send instructor notification email`);
      }

      return {
        success: studentEmailSent || instructorEmailSent,
        studentEmail: studentEmailSent,
        instructorEmail: instructorEmailSent
      };
    } catch (error) {
      console.error("Error in sendCPRConfirmationOnRegistration:", error);
      // Don't throw - we don't want registration to fail if email fails
      return { success: false, error: error.message };
    }
  }
);

/**
 * Test Authorize.net connection
 * Returns true if credentials are configured correctly
 */
exports.testAuthorizeNetConnection = onCall(
  {
    cors: [
      "http://localhost:5000",
      "http://localhost:8080",
      "https://courthouse-connect.web.app",
      "https://courthouse-connect.firebaseapp.com",
      "https://employees.courthousefit.com",
      "https://chconnect.app",
    ],
    region: "us-west1",
    secrets: [
      "AUTHORIZENET_API_LOGIN_ID",
      "AUTHORIZENET_TRANSACTION_KEY",
      "AUTHORIZENET_ENVIRONMENT",
    ],
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "User must be authenticated"
      );
    }

  const apiLoginId = process.env.AUTHORIZENET_API_LOGIN_ID;
  const transactionKey = process.env.AUTHORIZENET_TRANSACTION_KEY;
  const environment = process.env.AUTHORIZENET_ENVIRONMENT || "sandbox";

  if (!apiLoginId || !transactionKey) {
    return {
      success: false,
      message: "Authorize.net credentials not configured in environment variables",
    };
  }

  return {
    success: true,
    message: "Authorize.net credentials configured",
    environment: environment,
  };
});