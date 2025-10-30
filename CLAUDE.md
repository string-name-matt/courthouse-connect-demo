# Claude Code Assistant Guidelines

*This file provides instructions and context for Claude Code sessions working on this project.*

---

## 📚 Essential Reading

**FIRST STEP**: Always read `CLAUDE_NOTES.md` at the start of each session for:
- Current architecture decisions and patterns
- Previously solved problems and solutions
- Code patterns and conventions used in this project
- Migration status and current state

---

## 🏗️ Project Overview

**Courthouse Connect** - Flutter employee management and directory application with Firebase backend.

### Tech Stack
- **Frontend**: Flutter (Dart)
- **Backend**: Firebase (Auth, Firestore, Cloud Functions, Storage)
- **State Management**: Riverpod
- **UI**: Material Design with custom styling

### Key Business Context
- Employee management system for fitness club chain
- Admin features for employee CRUD operations
- Directory for employee contact information
- Profile management with privacy controls

---

## 🎯 Working Principles

### Code Quality Standards
1. **Follow existing patterns**: Always examine similar components before implementing
2. **Mobile-first responsive design**: Use utilities in `lib/utils/utils.dart`
3. **Privacy-conscious**: Respect data visibility rules (see CLAUDE_NOTES.md)
4. **Error handling**: Always provide user feedback via ScaffoldMessenger
5. **Clean up resources**: Especially Firebase app instances and timers

### Communication Style
- **Concise responses**: Keep explanations brief and focused
- **Show, don't just tell**: Provide working code examples
- **Explain complex changes**: Brief context for architectural decisions
- **Update documentation**: Add significant changes to CLAUDE_NOTES.md

---

## 🔧 Development Patterns

### File Structure Navigation
```
lib/
├── features/           # Feature-based organization
│   ├── admin/         # Admin-only features
│   ├── authentication/ # Auth screens and providers
│   ├── directory/     # Employee directory
│   └── home/          # Profile and main screens
├── models/            # Data models
├── services/          # Shared business logic
├── utils/             # Utility functions
└── providers/         # Global state management
```

### Common Imports to Know
```dart
// Essential utilities
import '../../utils/utils.dart';                    // isMobile(), responsive helpers
import '../../services/authorized_users_repo.dart';  // User data management
import '../../utils/phone_formatter.dart';          // Phone number formatting

// State management
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Firebase
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
```

---

## 🚨 Critical Patterns & Gotchas

### Firebase App Management
```dart
// ✅ CORRECT: Use secondary app for user creation
final secondary = await Firebase.initializeApp(
  name: 'unique-name-here',
  options: Firebase.app().options,
);

// ✅ ALWAYS clean up
try {
  // ... operations
} finally {
  await secondary?.delete();
}
```

### Data Migration Awareness
- Currently migrating from email-based to UID-based document IDs
- Use `allUsersProvider` filter to prevent duplicates
- Maintain dual-write compatibility during transition

### Responsive Design
```dart
// ✅ CORRECT: Use utility functions
if (isMobile(context)) {
  // Mobile layout
} else {
  // Desktop layout with constraints
  ConstrainedBox(
    constraints: BoxConstraints(maxWidth: 1000),
    child: // ... desktop layout
  )
}
```

### Privacy Controls
```dart
// ✅ Personal data visibility pattern
if (isOwnProfile || isAdmin) {
  // Show sensitive information
}
// Work-related information always visible
```

---

## 📝 Session Workflow

### Starting a Session
1. 📖 **Read CLAUDE_NOTES.md** for current context
2. 🔍 **Understand the request** and identify affected systems
3. 🏗️ **Examine existing patterns** in similar components
4. 💻 **Implement following established conventions**
5. ✅ **Test and validate** the solution
6. 📚 **Update CLAUDE_NOTES.md** with new insights

### Ending a Session
1. ✅ **Verify implementation** follows project patterns
2. 📝 **Update CLAUDE_NOTES.md** with:
   - New solutions or patterns discovered
   - Any architectural decisions made
   - Problems solved or avoided
   - Current state of features worked on
3. 🎯 **Briefly summarize** what was accomplished

---

## 🛠️ Code Style Preferences

### Naming Conventions
- **Files**: `snake_case.dart`
- **Classes**: `PascalCase`
- **Methods/Variables**: `camelCase`
- **Constants**: `UPPER_SNAKE_CASE`

### Widget Organization
- Private helper methods at bottom of class
- Build methods before helper methods
- Group related functionality together
- Use `part of` for large widget files

### Error Handling
```dart
// ✅ PREFERRED pattern
try {
  // operation
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Success message'))
  );
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e'))
  );
}
```

---

## 📱 Testing & Debugging

### Responsive Testing
- Test mobile (< 650px), tablet (< 1000px), desktop (> 1000px)
- Verify layouts work across breakpoints
- Check component spacing and readability

### Common Debug Points
- User authentication state
- Data loading and error states  
- Firebase app instance management
- Responsive layout behavior

---

## 🎯 Success Metrics

A session is successful when:
- ✅ Code follows existing project patterns
- ✅ Features work responsively across screen sizes
- ✅ User privacy and security are maintained
- ✅ Error states are handled gracefully
- ✅ Documentation is updated appropriately

---

*Use this guide to maintain consistency across all Claude Code sessions. When in doubt, refer to existing similar components in the codebase.*