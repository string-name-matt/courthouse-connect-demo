# Claude Code Session Notes

*This file contains technical notes, solutions, and context from previous Claude Code sessions to
maintain consistency and avoid repeating solved problems.*

---

## Architecture & Data Migration (Current)

### UID-Based vs Email-Based Documents

- **Status**: Currently migrating from email-based document IDs to UID-based document IDs
- **Implementation**: Dual-write system during migration via
  `AuthorizedUsersRepo.dualWriteDuringMigration = true`
- **UI Filter**: `allUsersProvider` filters out email-based documents (those containing '@') to
  prevent duplicates
- **Location**: `lib/features/authentication/providers/all_users_provider.dart:15`

### Employee Creation Flow

- **Method**: Uses secondary Firebase app instances to prevent automatic login as created user
- **Key Pattern**:
  ```dart
  // Create secondary app to avoid session swap
  final primary = Firebase.app();
  secondary = await Firebase.initializeApp(
    name: 'secondary-add-employee',
    options: primary.options,
  );
  final secondaryAuth = FirebaseAuth.instanceFor(app: secondary);
  ```
- **Temp Password**: `"CourthouseConnect1977!"` (always require password change)
- **Location**:
  `lib/features/admin/employee_management/widgets/add_employee_form/form_submission.dart`

---

## Authentication & Security

### Archive vs Delete Employee System

- **Archive Function**: Sets `isActive: false` + `archivedAt` timestamp, preserves all data
- **Delete Function**: Permanently removes from Firestore (but keeps Firebase Auth user)
- **Login Validation**: `AuthService._validateActiveUser()` checks `isActive` status after
  successful login
- **Custom Error Codes**: `account-disabled` (archived), `account-not-found` (unauthorized)
- **Location**: `lib/core/services/auth_service.dart:87` and
  `lib/features/admin/employee_management/services/delete_employee_service.dart`

### Admin Verification Pattern

```dart
// Check admin status from Firestore user profile
final profile = await
_userRepo.fetchCurrentUserProfile
();

final isAdmin = profile?['isAdmin'] ?? false;
```

---

## UI/UX Patterns & Components

### Profile Screen Privacy Controls

- **Personal Phone**: Only visible to owner or admin users
- **Elevate Phone**: Always visible (work-related)
- **Clickable Contacts**: Email/phone fields launch native apps via `url_launcher`
- **Implementation**: `_buildClickableInfoTile()` with dual tap zones (icon + text)

### Responsive Design Utilities

- **Utility File**: `lib/utils/utils.dart`
- **Key Functions**: `isMobile(context)`, `isTablet(context)`, `isChromebook(context)`
- **Desktop Breakpoint**: 650px for mobile, 1000px for tablet, 1377px for chromebook
- **Pattern**: Mobile-first design with desktop enhancements (multi-column layouts)

### News Feature Navigation & Performance

- **Desktop Navigation**: Multi-article scrolling (4 at a time) for smoother UX
- **Implementation**: `_navigateMultipleArticles()` method in `NewsSectionLayout`
- **Animation**: 600ms duration with `Curves.easeInOutCubic` for smooth transitions
- **Image Optimization**: Enhanced `CachedNetworkImage` with memory caching and fade transitions
- **Location**: `lib/features/news/news_section_layout.dart:87` and `lib/features/news/news_article_card.dart:322`

```dart
// Desktop navigation - moves multiple articles at once
void _navigateMultipleArticles(bool forward) {
  final articlesPerView = (1 / widget.viewportFraction).floor();
  final articlesToMove = articlesPerView.clamp(1, widget.articles.length);
  // ... smooth animation logic
}
```

### Courtney's Corner Performance & Search Optimizations

- **Smart Caching**: 5-minute cache timeout for help articles to reduce Firestore calls
- **Batch Operations**: Replace individual document fetches with batch requests
- **Enhanced Loading**: Realistic skeleton UI matching actual content structure
- **Fallback Search**: AI search with traditional search fallback for reliability
- **Location**: `lib/features/courtneys_corner/providers/help_article_provider.dart:69`

**Enhanced Search System**:
- **Multi-tier Scoring**: Weighted scoring for title, description, keywords, and content
- **Content Search**: Searches actual article content, not just metadata
- **Fuzzy Matching**: Handles typos and variations (60% similarity threshold)
- **Partial Matching**: Finds word variations and substring matches
- **Synonym Support**: Built-in synonym matching for common terms
- **Lower Threshold**: Reduced from 0.8 to 0.3 for better recall while maintaining relevance

```dart
// Enhanced search with multiple scoring strategies
double totalScore = 0.0;
// 1. Exact phrase matching (highest priority)
// 2. Individual word matching (weighted by field)
// 3. Fuzzy matching (typos/variations)
// 4. Partial word matching
// 5. Synonym matching
```

---

## HR Board Feature (In Progress - Phase 1)

### Overview
Replacing manual Trello/Gravity Forms HR intake process with in-app kanban board for employee onboarding, rehires, wage updates, and tech requests.

### Phase 1 Implementation Status

**✅ COMPLETED:**
1. **Data Models** (`lib/hr_board/hr_card_model.dart`)
   - `HrCard`: Full card model with type, status, employee info, flags, search index
   - `HrComment`: Comment model for card discussions
   - Types: `new_hire`, `rehire`, `wage_update`, `tech_request`
   - Statuses: `intake`, `review`, `docs`, `complete`

2. **Firestore Service** (`lib/hr_board/hr_board_service.dart`)
   - `watchCards()`: Stream cards from last 90 days
   - `createCard()`, `updateCard()`, `updateStatus()`: CRUD operations
   - `addComment()`, `watchComments()`: Comment management
   - Collection: `hr_board_cards` with `comments` subcollection

3. **Filters Model** (`lib/hr_board/hr_board_filters.dart`)
   - Filter by: query, types, statuses, clubs, date range, assignees
   - Client-side filtering with `matches()` predicate
   - Search across: employee name, email, position, club, wage summary, notes

4. **Providers** (`lib/hr_board/hr_board_provider.dart`)
   - `hrCardsStreamProvider`: Streams all cards
   - `hrBoardFiltersProvider`: Current filter state
   - `filteredHrCardsProvider`: Applies filters to cards
   - `hrCardsByStatusProvider`: Groups cards by status for kanban columns
   - `selectedHrCardIdProvider`: Tracks selected card for dialog

5. **Basic UI** (`lib/hr_board/hr_board_screen.dart`)
   - 4-column kanban board: Intake (blue), HR Review (orange), Docs (purple), Complete (green)
   - Card tiles with: employee name, type badge, club, position, effective date, wage summary
   - Flag chips for: keys issued, needs signature, tech request
   - FAB for "New HR Card" (placeholder)
   - Empty states and loading/error handling

6. **User Model Updates**
   - Added `isHrUser` field to `UserModel` (`lib/models/user_model.dart`)
   - Added `isHrUser` getter to `AppUser` (`lib/providers/app_user_provider.dart`)
   - HR users can access board alongside admins

7. **Admin Integration**
   - Added "HR Board" nav item to admin sidebar (index 5, badge icon)
   - Visible to users with `isAdmin || isHrUser`
   - Route registered in `AdminScreen` (case 5)

**🚧 TODO - Phase 1 Remaining:**
1. **Search & Filters UI**
   - Global search TextField in AppBar
   - Filter button opening modal with: type, status, club, date range pickers
   - Active filters chip row with clear (x) buttons
   - Wire to `hrBoardFiltersProvider`

2. **Card Dialog** (`lib/hr_board/hr_card_dialog.dart`)
   - View/edit card details (all fields read-only initially)
   - Status dropdown to move cards between columns
   - Comments section with add comment box
   - Activity/comment counts display
   - Close dialog updates `selectedHrCardIdProvider`

3. **Create Card Dialog**
   - FAB opens dialog with form fields:
     - Employee (dropdown or null for new hire)
     - Type (new_hire/rehire/wage_update/tech_request)
     - Club, Position, Effective Date
     - Wage Summary (text field)
     - Membership Eligible, Keys Issued, Needs Signature, Tech Request (checkboxes)
     - Supervisor Email, Shifts, Notes (text fields)
   - Build search index on save
   - Call `createCard()` and send HR notification

4. **Notifications Integration**
   - Extend `lib/notification_system/notification_service.dart` (or similar)
   - Add `notifyGroup()` method for HR group notifications
   - Send notification on card creation: "New {type} for {employee}" with deep link
   - Link format: `/admin/hr-board?card={id}` (or use `selectedHrCardIdProvider`)

**🔮 Phase 2 - Form Integration (Not Started):**
- Wire "Add Employee" submit flow to create `new_hire` card
- Wire "Wage Update" form to create `wage_update` card
- Email notifications via Mailgun when cards change status
- Drag & drop between columns (optional UX enhancement)

### Firestore Structure
```
hr_board_cards/
  {cardId}/
    - type: "new_hire" | "rehire" | "wage_update" | "tech_request"
    - status: "intake" | "review" | "docs" | "complete"
    - employeeId: string? (null for new hires not yet created)
    - createdByUserId: string
    - assignees: string[]
    - club, position, effectiveDate, wageSummary, supervisorEmail, shifts, notes: string?
    - membershipEligible, keysIssued, needsSignature, techRequest: bool
    - createdAt, updatedAt: Timestamp
    - activityCount, commentCount: int
    - searchIndex: string[]

    comments/
      {commentId}/
        - cardId, userId, text: string
        - createdAt: Timestamp
```

### Security Rules Needed
```
// HR board cards - admins and HR users only
match /hr_board_cards/{cardId} {
  allow read, write: if request.auth != null &&
    (get(/databases/$(database)/documents/businesses/courthouse_club_fitness/authorized_users/$(request.auth.uid)).data.isAdmin == true ||
     get(/databases/$(database)/documents/businesses/courthouse_club_fitness/authorized_users/$(request.auth.uid)).data.isHrUser == true);

  match /comments/{commentId} {
    allow read, write: if request.auth != null &&
      (get(/databases/$(database)/documents/businesses/courthouse_club_fitness/authorized_users/$(request.auth.uid)).data.isAdmin == true ||
       get(/databases/$(database)/documents/businesses/courthouse_club_fitness/authorized_users/$(request.auth.uid)).data.isHrUser == true);
  }
}
```

### Testing Checklist for Phase 1
- [ ] Set `isHrUser: true` for 2-3 test users in Firestore
- [ ] "HR Board" appears in admin sidebar for admin and HR users
- [ ] Board loads with 4 empty columns
- [ ] Create sample card manually in Firestore to test display
- [ ] Verify card shows in correct column by status
- [ ] Test employee name lookup (if employeeId is set)
- [ ] Test type badges and flag chips render correctly

### Next Session Instructions
**Pick up here:** Implement Step 4 from the original plan:
1. Add global search TextField to AppBar
2. Add filter button that opens modal with filter options
3. Create card dialog for viewing/editing cards
4. Create "New HR Card" dialog accessible from FAB
5. Wire up `hrBoardFiltersProvider` to UI
6. Add HR group notifications when cards are created

**Reference Files:**
- Original spec in chat history (search "PHASE 1 — Implement In-App HR Board")
- Marketing board patterns: `lib/features/marketing_board/` (similar structure)
- Existing notification system: Search for notification service to extend

---

## CPR Registration System (In Progress)

### Overview
Employee-facing CPR registration system replacing Gravity Forms. Allows employees to register for In-Person or Online (Renewal Only) CPR classes with integrated Authorize.net payment processing.

### Implementation Status

**✅ COMPLETED - Phase 1:**

1. **Data Models** (`lib/models/cpr_class_model.dart`)
   - `CPRClass`: Course type, date, time slot, capacity, price, enrollment count
   - `CPRRegistration`: Participant info, class details, payment status, transaction ID
   - Course types: `in-person`, `online-renewal`
   - Payment statuses: `pending`, `completed`, `failed`

2. **Admin Dashboard Integration** (`lib/features/admin/screens/admin_dashboard.dart`)
   - CPR Classes card showing total classes and upcoming count
   - "Manage Classes" button navigates to `/admin/cpr-management`
   - Stats: total classes, upcoming classes, registrations, revenue
   - Firestore query: `cpr_classes` collection filtered by `isActive: true`

3. **CPR Management Screen** (`lib/features/admin/screens/admin_settings_screen.dart` - via Settings > CPR Classes)
   - **Stats Header**: Total classes, upcoming classes, total registrations, revenue
   - **Tabbed Interface**: Separate tabs for In-Person and Online classes
   - **Class Cards**: Shows date, time, enrollment progress, capacity, price
   - **Visual Status Indicators**:
     - Red: Full classes
     - Orange: 75%+ enrollment
     - Green: Available spots
     - Grey: Past classes
   - **Class Management**:
     - Add new classes (FAB button)
     - Edit existing classes (date, time, capacity, price)
     - View registrations per class with participant details
     - Delete/deactivate classes
     - **Move Participant Feature**: Allows moving participants between classes
       - Shows available classes (future, not full, not current)
       - Atomic batch update: updates registration + decrements old class + increments new class
       - Success notifications with class date
     - **Remove Participant Feature**: Delete participant from class
       - Confirmation dialog
       - Decrements class enrollment count
       - Shows success feedback
   - **Add/Edit Dialog**: Form for course type, date, time slot, capacity, price
   - **Registrations Dialog**: Enhanced participant cards with:
     - Full contact info (email, phone)
     - Payment status badge (PENDING/COMPLETED)
     - Registration date
     - "Move Class" button - transfers to different class
     - "Remove" button - deletes registration
     - Real-time enrollment count in header

**🚧 IN PROGRESS - Phase 2 (Payment Integration):**

1. **Authorize.net Payment Integration** - **CURRENT FOCUS**
   - **Strategy**: Build complete payment flow with mock service first, swap in real API later
   - **Payment Form UI** (`lib/features/forms/widgets/cpr_registration_form.dart`):
     - Professional payment form matching Gravity Forms style
     - Credit card number field with card type detection (Visa, MC, Amex, Discover)
     - Expiration date dropdowns (Month/Year)
     - CVV field with security icon
     - Cardholder name field
     - Billing address section (Street, Address Line 2, City, State dropdown, ZIP)
     - Total cost display with green badge
   - **Mock Payment Service** (`lib/services/payment/mock_payment_service.dart`):
     - Simulates Authorize.net API responses
     - Returns success/failure based on test card numbers
     - Includes realistic delays for UX testing
     - Easy swap point for real API integration
   - **Real Payment Service** (`lib/services/payment/authorizenet_service.dart`) - Ready for later:
     - Uses Firebase Functions to securely process payments
     - Cloud Function: `processAuthorizeNetPayment`
     - Stores credentials via Firebase config (never in code)

2. **Authorize.net Credentials** (from screenshot - API Credentials and Keys page):
   - **API Login ID**: `6L7w5VBqnxx` (visible in screenshot)
   - **Transaction Key**: Generate new key from Authorize.net dashboard
   - **Public Client Key**: Optional for Accept.js (client-side tokenization)
   - **Storage**: Use Firebase Functions config:
     ```bash
     firebase functions:config:set authorizenet.apiloginid="YOUR_API_LOGIN_ID"
     firebase functions:config:set authorizenet.transactionkey="YOUR_TRANSACTION_KEY"
     firebase functions:config:set authorizenet.environment="sandbox"  # or "production"
     ```
   - **Security Note**: NEVER commit API keys to Git repo

3. **Two-Step Registration Flow**:
   - **Step 1 - Class Selection**: User picks course type and class date
   - **Step 2 - Payment**: Professional payment form with card details
   - **Submit**: Creates pending registration → Processes payment → Updates to completed
   - **Success**: Updates class `currentEnrollment` count, shows confirmation
   - **Failure**: Marks registration as failed, allows retry

4. **Public CPR Registration Form** - IN PROGRESS:
   - Auto-fills user info from logged-in employee profile
   - Course selection dropdown: In-Person / Online (Renewal Only)
   - Dynamic class date dropdown based on course selection
   - Display class details: date, time, price, availability
   - Sold out indicator for full classes
   - Validation: Required fields, email format, phone format

3. **Registration Flow**
   - Submit form → Create pending registration → Process payment → Update to completed
   - On success: Update class `currentEnrollment` count
   - On failure: Mark registration as failed, allow retry
   - Email confirmation to participant
   - Admin notification of new registration

4. **Email Notifications**
   - **Registration Confirmation**: Sent to participant with class details, receipt
   - **Admin Notification**: New registration alert to HR/admin group
   - **Reminder Email**: 24-48 hours before class (optional)
   - **Cancellation Policy**: Email if class is cancelled by admin

5. **Move Participant Feature**
   - From registrations dialog, add "Move to Different Class" button
   - Show available classes dropdown
   - Transfer registration, update enrollment counts
   - Send notification email about class change

### Firestore Structure
```
businesses/courthouse_club_fitness/
  cpr_classes/
    {classId}/
      - courseType: "in-person" | "online-renewal"
      - classDate: Timestamp
      - timeSlot: string? (e.g., "10:00 AM - 12:00 PM")
      - maxCapacity: int
      - currentEnrollment: int
      - price: double
      - isActive: bool
      - createdAt: Timestamp

  cpr_registrations/
    {registrationId}/
      - firstName, lastName, email, phone: string
      - classId: string (reference to cpr_classes doc)
      - courseType: string
      - classDate: Timestamp (denormalized for queries)
      - timeSlot: string?
      - amountPaid: double
      - paymentStatus: "pending" | "completed" | "failed"
      - transactionId: string?
      - registeredAt: Timestamp
      - userId: string? (if logged in employee)
```

### Security Rules Needed
```javascript
// CPR classes - read by all authenticated users, write by admins only
match /businesses/{businessId}/cpr_classes/{classId} {
  allow read: if request.auth != null;
  allow write: if request.auth != null &&
    get(/databases/$(database)/documents/businesses/$(businessId)/authorized_users/$(request.auth.uid)).data.isAdmin == true;
}

// CPR registrations - read/write by admins, create by authenticated users
match /businesses/{businessId}/cpr_registrations/{registrationId} {
  allow read: if request.auth != null &&
    (get(/databases/$(database)/documents/businesses/$(businessId)/authorized_users/$(request.auth.uid)).data.isAdmin == true ||
     resource.data.userId == request.auth.uid);
  allow create: if request.auth != null;
  allow update, delete: if request.auth != null &&
    get(/databases/$(database)/documents/businesses/$(businessId)/authorized_users/$(request.auth.uid)).data.isAdmin == true;
}
```

### Authorize.net Configuration
- **API Login ID**: Store in environment variables or Firebase Remote Config
- **Transaction Key**: Secure storage, never commit to repo
- **Test Mode**: Use sandbox credentials during development
- **Live Mode**: Switch to production credentials only when ready
- **Accepted Cards**: Visa, Mastercard, American Express, Discover

### Routes to Add
```dart
// Main app routes
'/forms/cpr-registration': (context) => CPRRegistrationForm(),

// Admin routes
'/admin/cpr-management': (context) => CPRManagementScreen(),
```

### Next Session Instructions
**Pick up here:** Implement Phase 2 starting with:
1. Create public CPR registration form with course/class selection
2. Integrate Authorize.net SDK for payment processing
3. Wire up registration submission flow
4. Add email notifications for confirmations and admin alerts
5. Implement move participant feature
6. Add route configuration for public access

**Testing Checklist:**
- [ ] Create sample In-Person and Online classes in Firestore
- [ ] Verify classes appear in management screen
- [ ] Test adding new class via dialog
- [ ] Test editing class capacity/price
- [ ] Create test registration manually in Firestore
- [ ] Verify enrollment count updates
- [ ] Test class full status indicator
- [ ] Set up Authorize.net sandbox account
- [ ] Test payment processing with test card numbers

---

## Error Patterns & Solutions

### Firebase Function Issues (Avoided)

- **Problem**: Cloud functions with admin verification were failing with 401/403 errors
- **Solution**: Moved employee creation back to client-side with secondary Firebase app
- **Context**: User preferred avoiding cloud functions complexity

### Duplicate Employee Display

- **Problem**: Both UID-based and email-based documents showing in UI
- **Solution**: Filter documents by checking if ID contains '@' symbol
- **Code**: `querySnapshot.docs.where((doc) => !doc.id.contains('@'))`

### Session Swap During Employee Creation

- **Problem**: Creating new employee automatically logged admin out
- **Solution**: Use secondary Firebase app instance for user creation
- **Cleanup**: Always `await secondary?.delete()` in finally block

---

## Development Patterns

### File Organization

- **Feature Structure**: `lib/features/[feature]/[screens|widgets|services|providers]/`
- **Shared Utilities**: `lib/utils/` and `lib/services/`
- **Part Files**: Large widgets split using `part of` directive for maintainability

### Error Handling Standards

- **User Feedback**: Always use ScaffoldMessenger for user-facing errors
- **Logging**: `print()` for development, `debugPrint()` for production-safe logs
- **Graceful Degradation**: Provide fallbacks for failed operations

### State Management

- **Provider**: Uses Riverpod throughout the app
- **Pattern**: AsyncValue.when() for loading/error/data states
- **Caching**: Manual cache management with refresh capabilities

---

## Common Commands & Scripts

### Development Environment

- **Flutter Commands**: `flutter run`, `flutter build web --release`
- **Linting**: ESLint for cloud functions (double quotes, no unused vars in catch)

---

## Notes for Future Sessions

### Current State (as of Session End)

1. ✅ Employee creation working with secondary Firebase apps
2. ✅ Archive employee functionality implemented
3. ✅ Login validation for inactive accounts
4. ✅ Profile screen responsive design with privacy controls
5. ✅ Duplicate employee filtering in place
6. ✅ Directory defaults to active employees only (inactive hidden by default)
7. ✅ Directory Active Status filter restricted to admin users only
8. ✅ News desktop navigation improved (4 articles at a time)
9. ✅ News image loading optimized with memory caching and smooth transitions
10. ✅ Courtney's Corner performance optimized with smart caching and batch operations
11. ✅ Fixed lastActiveTime updates to properly write to both UID and legacy email documents
12. ✅ Enhanced Courtney's Corner search with multi-tier scoring, content search, and fuzzy matching
13. ✅ Fixed Courtney's Corner loading freeze and improved skeleton UI for desktop
14. ✅ Eliminated sidebar loading spinner with optimized skeleton and cached providers
15. ✅ Centered search section properly accounting for 280px sidebar offset on desktop
16. ✅ **HR Board Phase 1 - Data Layer & Basic UI Complete** (see HR Board section above)
17. ✅ **CPR Management - Move & Remove Participants Complete** (see CPR section above)
18. 🚧 **CPR Payment Integration - Ready to build mock service** (IN PROGRESS)

### Latest Session (October 27, 2025) - Courtney's Corner Management Dashboard
**What we just completed:**
- Built comprehensive Article Management Dashboard for admin users
- Unified interface for managing categories, subcategories, and articles
- Inline editing capabilities without navigating between screens
- Quick actions for common tasks (edit, delete, move, duplicate articles)

**New Files Created:**
- `lib/features/courtneys_corner/screens/article_management_screen.dart` - Main dashboard
- `lib/features/courtneys_corner/widgets/management/management_stats_bar.dart` - Stats display
- `lib/features/courtneys_corner/widgets/management/category_management_panel.dart` - Category tree
- `lib/features/courtneys_corner/widgets/management/category_tree_item.dart` - Individual category item
- `lib/features/courtneys_corner/widgets/management/article_list_panel.dart` - Article list
- `lib/features/courtneys_corner/widgets/management/article_management_card.dart` - Article card
- `lib/features/courtneys_corner/dialogs/quick_edit_article_dialog.dart` - Quick edit dialog

**Modified Files:**
- `lib/features/courtneys_corner/services/help_article_service.dart` - Added updateArticle and duplicateArticle methods
- `lib/features/admin/screens/admin_screen.dart` - Added route for Article Management (case 6)
- `lib/features/admin/widgets/admin_sidebar.dart` - Added "Courtney's Corner" navigation item

**Features Implemented:**
1. **Dual-panel layout** (desktop) with categories on left, articles on right
2. **Inline category editing** - rename and delete categories without dialogs
3. **Category reordering** - drag and drop to reorganize categories
4. **Article quick actions** - edit, move, duplicate, delete with single clicks
5. **Quick Edit Dialog** - change title, description, category, visibility without full editor
6. **Search and filtering** - find articles by title, description, or keywords
7. **Visual stats bar** - shows total categories and articles at a glance
8. **Responsive design** - mobile uses tabs, desktop uses side-by-side panels

**Next Steps (if needed):**
1. Add drag-and-drop for articles to move between categories
2. Add bulk selection and batch operations (already partially implemented)
3. Add category color coding or icons
4. Add article versioning/history
5. Add advanced filters (by date, expiration, keywords)

**To continue this work:**
- Reference CPR Registration System section above for full context
- Authorize.net credentials stored in screenshot (see Phase 2, item 2)
- Use Firebase Functions config for storing keys securely
- Test card numbers for Authorize.net sandbox mode

### Known TODOs

- [ ] Profile picture upload functionality (placeholder exists)
- [ ] Edit profile screen implementation
- [ ] Settings screen implementation
- [ ] Complete migration from email-based to UID-based documents
- [ ] **HR Board Phase 1 - Complete remaining features** (search, filters, card dialog, notifications)
- [ ] **HR Board Phase 2** - Integrate with Add Employee and Wage Update flows
- [x] **Courtney's Corner Management Dashboard** - Unified admin interface for articles/categories

### Migration Considerations

- Keep `dualWriteDuringMigration = true` until fully migrated
- Monitor for any remaining email-based document references
- Eventually remove legacy email-based document cleanup code

---

## Debugging Tips

### Common Issues

1. **Employee duplicates**: Check `allUsersProvider` filter
2. **Login failures**: Check `isActive` status in user profile
3. **Creation failures**: Verify secondary Firebase app cleanup
4. **UI layout issues**: Check responsive breakpoints in `utils.dart`

### Useful Log Patterns

```dart
print
('✅ Success: [operation]
'
); // Success
print('❌ Error: [operation]'); // Error  
print('ℹ️ Info: [operation]'
); // Information
```

---

*Last updated: September 2025*
*Next session: Reference this file for context and consistency*