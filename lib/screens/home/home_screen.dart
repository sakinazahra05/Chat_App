
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../chat/chat_screen.dart';
import '../search/search_screen.dart';

class HomeScreen extends ConsumerWidget {
const HomeScreen({super.key});

@override
Widget build(
BuildContext context,
WidgetRef ref,
) {
final usersAsync = ref.watch(allUsersProvider);
final chatsAsync = ref.watch(userChatsProvider);
final filteredUsers = ref.watch(filteredUsersProvider);
final myUid = ref.watch(currentUidProvider);

final searchQuery = ref
    .watch(userSearchQueryProvider)
    .trim()
    .toLowerCase();

return Scaffold(
backgroundColor: const Color(0xFFF7F8FC),

appBar: AppBar(
elevation: 0,
backgroundColor: const Color(0xFFF7F8FC),
surfaceTintColor: Colors.transparent,
foregroundColor: Colors.black87,
titleSpacing: 20,

title: const Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'ChatApp',
style: TextStyle(
color: Colors.black87,
fontSize: 25,
fontWeight: FontWeight.w800,
letterSpacing: -0.6,
),
),
SizedBox(height: 2),
Text(
'Stay connected',
style: TextStyle(
color: Colors.grey,
fontSize: 12,
fontWeight: FontWeight.w500,
),
),
],
),

actions: [
Container(
margin: const EdgeInsets.only(right: 6),
decoration: BoxDecoration(
color: Colors.white,
shape: BoxShape.circle,
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.06),
blurRadius: 12,
offset: const Offset(0, 4),
),
],
),
child: IconButton(
icon: const Icon(
Icons.search_rounded,
color: Colors.black87,
size: 22,
),
onPressed: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => const SearchScreen(),
),
);
},
),
),

Container(
margin: const EdgeInsets.only(right: 16),
decoration: BoxDecoration(
color: Colors.white,
shape: BoxShape.circle,
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.06),
blurRadius: 12,
offset: const Offset(0, 4),
),
],
),
child: PopupMenuButton<String>(
color: Colors.white,
surfaceTintColor: Colors.white,

icon: const Icon(
Icons.more_horiz_rounded,
color: Colors.black87,
size: 23,
),

shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(18),
),

onSelected: (value) {
if (value == 'logout') {
_showLogoutDialog(context, ref);
} else if (value == 'delete') {
_showDeleteAccountDialog(
context,
ref,
);
}
},

itemBuilder: (_) => const [
PopupMenuItem<String>(
value: 'logout',
child: Row(
children: [
Icon(
Icons.logout_rounded,
color: Colors.black87,
),
SizedBox(width: 12),
Text(
'Log Out',
style: TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w600,
),
),
],
),
),

PopupMenuItem<String>(
value: 'delete',
child: Row(
children: [
Icon(
Icons.delete_forever_rounded,
color: Colors.red,
),
SizedBox(width: 12),
Text(
'Delete Account',
style: TextStyle(
color: Colors.red,
fontWeight: FontWeight.w600,
),
),
],
),
),
],
),
),
],

bottom: PreferredSize(
preferredSize: const Size.fromHeight(72),
child: Padding(
padding: const EdgeInsets.fromLTRB(
18,
8,
18,
14,
),
child: Container(
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.05),
blurRadius: 18,
offset: const Offset(0, 6),
),
],
),

child: TextField(
onChanged: (value) {
ref
    .read(
userSearchQueryProvider.notifier,
)
    .state = value;
},

// SEARCH TEXT IS BLACK
style: const TextStyle(
color: Colors.black,
fontWeight: FontWeight.w500,
),

// SEARCH CURSOR IS BLACK
cursorColor: Colors.black,

decoration: InputDecoration(
hintText: 'Search people',

// SEARCH HINT IS BLACK
hintStyle: const TextStyle(
color: Colors.black54,
),

prefixIcon: const Icon(
Icons.search_rounded,
color: Colors.black54,
),

suffixIcon: searchQuery.isNotEmpty
? IconButton(
icon: const Icon(
Icons.close_rounded,
color: Colors.black54,
),
onPressed: () {
ref
    .read(
userSearchQueryProvider
    .notifier,
)
    .state = '';
},
)
    : const Icon(
Icons.tune_rounded,
color: Colors.black54,
),

border: InputBorder.none,

contentPadding:
const EdgeInsets.symmetric(
vertical: 16,
),
),
),
),
),
),
),

body: usersAsync.when(
loading: () => const Center(
child: CircularProgressIndicator(),
),

error: (_, __) => Center(
child: Text(
'Unable to load users',
style: TextStyle(
color: Colors.grey.shade700,
fontWeight: FontWeight.w600,
),
),
),

data: (users) {
final userMap = <String, UserModel>{
for (final user in users)
user.uid: user,
};

return chatsAsync.when(
loading: () {
return _buildPeopleList(
context,
filteredUsers,
);
},

error: (_, __) {
return _buildPeopleList(
context,
filteredUsers,
);
},

data: (chats) {
if (searchQuery.isNotEmpty) {
return _buildPeopleList(
context,
filteredUsers,
);
}

if (chats.isNotEmpty) {
return _buildChatList(
context,
chats,
userMap,
myUid,
);
}

return _buildPeopleList(
context,
filteredUsers,
);
},
);
},
),
);
}

Widget _buildChatList(
BuildContext context,
List<ChatModel> chats,
Map<String, UserModel> userMap,
String myUid,
) {
return ListView.builder(
padding: const EdgeInsets.fromLTRB(
12,
10,
12,
30,
),
itemCount: chats.length,
itemBuilder: (context, index) {
final chat = chats[index];

final otherUid = chat.participants.firstWhere(
(uid) => uid != myUid,
orElse: () => '',
);

if (otherUid.isEmpty) {
return const SizedBox.shrink();
}

final otherUser = userMap[otherUid];

if (otherUser == null) {
return const SizedBox.shrink();
}

final unreadCount = chat.unreadFor(myUid);

return _PremiumChatTile(
user: otherUser,
lastMessage: chat.lastMessage,
lastMessageTime:
chat.lastMessageTime?.toDate(),
unreadCount: unreadCount,
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => ChatScreen(
otherUser: otherUser,
),
),
);
},
);
},
);
}

Widget _buildPeopleList(
BuildContext context,
List<UserModel> users,
) {
if (users.isEmpty) {
return Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Container(
height: 90,
width: 90,
decoration: BoxDecoration(
color: Colors.white,
shape: BoxShape.circle,
boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.06),
blurRadius: 20,
),
],
),
child: const Icon(
Icons.people_outline_rounded,
size: 42,
color: Colors.grey,
),
),

const SizedBox(height: 18),

const Text(
'No people found',
style: TextStyle(
color: Colors.black87,
fontSize: 18,
fontWeight: FontWeight.w700,
),
),

const SizedBox(height: 6),

Text(
'Try searching for another person',
style: TextStyle(
color: Colors.grey.shade600,
),
),
],
),
);
}

return ListView.builder(
padding: const EdgeInsets.fromLTRB(
12,
10,
12,
30,
),
itemCount: users.length,
itemBuilder: (context, index) {
final user = users[index];

return _PremiumPeopleTile(
user: user,
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => ChatScreen(
otherUser: user,
),
),
);
},
);
},
);
}

Future<void> _showLogoutDialog(
BuildContext context,
WidgetRef ref,
) async {
final result = await showDialog<bool>(
context: context,
builder: (dialogContext) {
return AlertDialog(
backgroundColor: Colors.white,
surfaceTintColor: Colors.white,

shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(24),
),

title: const Text(
'Log Out?',
style: TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w800,
),
),

content: const Text(
'Are you sure you want to log out of ChatApp?',
style: TextStyle(
color: Colors.black87,
),
),

actions: [
TextButton(
onPressed: () {
Navigator.pop(
dialogContext,
false,
);
},
child: const Text(
'Cancel',
style: TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w600,
),
),
),

FilledButton(
style: FilledButton.styleFrom(
backgroundColor:
Theme.of(context)
    .colorScheme
    .primary,
foregroundColor: Colors.white,
),

onPressed: () {
Navigator.pop(
dialogContext,
true,
);
},

child: const Text(
'Log Out',
style: TextStyle(
color: Colors.white,
fontWeight: FontWeight.w700,
),
),
),
],
);
},
);

if (result == true) {
await ref
    .read(authServiceProvider)
    .logout();
}
}

Future<void> _showDeleteAccountDialog(
BuildContext context,
WidgetRef ref,
) async {
final passwordController =
TextEditingController();

try {
await showDialog(
context: context,
builder: (dialogContext) {
return AlertDialog(
backgroundColor: Colors.white,
surfaceTintColor: Colors.white,

shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(24),
),

title: const Row(
children: [
Icon(
Icons.warning_amber_rounded,
color: Colors.red,
),

SizedBox(width: 8),

Expanded(
child: Text(
'Delete Account',
style: TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w800,
),
),
),
],
),

content: Column(
mainAxisSize: MainAxisSize.min,
children: [
const Text(
'This permanently deletes your account. '
'This action cannot be undone.',
style: TextStyle(
color: Colors.black87,
),
),

const SizedBox(height: 18),

TextField(
controller: passwordController,
obscureText: true,

// PASSWORD TEXT ALSO BLACK
style: const TextStyle(
color: Colors.black,
),

cursorColor: Colors.red,

decoration: InputDecoration(
labelText: 'Enter your password',

labelStyle: const TextStyle(
color: Colors.black54,
),

prefixIcon: const Icon(
Icons.lock_outline,
color: Colors.black54,
),

border: OutlineInputBorder(
borderRadius:
BorderRadius.circular(16),
),

focusedBorder: OutlineInputBorder(
borderRadius:
BorderRadius.circular(16),

borderSide: const BorderSide(
color: Colors.red,
width: 1.5,
),
),
),
),
],
),

actions: [
TextButton(
onPressed: () {
Navigator.pop(dialogContext);
},

child: const Text(
'Cancel',
style: TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w600,
),
),
),

FilledButton(
style: FilledButton.styleFrom(
backgroundColor: Colors.red,
foregroundColor: Colors.white,
),

onPressed: () async {
final password =
passwordController.text.trim();

if (password.isEmpty) {
ScaffoldMessenger.of(
context,
).showSnackBar(
const SnackBar(
content: Text(
'Please enter your password',
),
),
);
return;
}

try {
await ref
    .read(authServiceProvider)
    .deleteAccount(
password: password,
);

if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}
} catch (e) {
if (dialogContext.mounted) {
ScaffoldMessenger.of(
dialogContext,
).showSnackBar(
SnackBar(
content: Text(
'Could not delete account: $e',
),
),
);
}
}
},

child: const Text(
'Delete Permanently',
style: TextStyle(
color: Colors.white,
fontWeight: FontWeight.w700,
),
),
),
],
);
},
);
} finally {
passwordController.dispose();
}
}
}

class _PremiumChatTile extends StatelessWidget {
final UserModel user;
final String lastMessage;
final DateTime? lastMessageTime;
final int unreadCount;
final VoidCallback onTap;

const _PremiumChatTile({
required this.user,
required this.lastMessage,
required this.lastMessageTime,
required this.unreadCount,
required this.onTap,
});

@override
Widget build(BuildContext context) {
final primary =
Theme.of(context).colorScheme.primary;

final hasUnread = unreadCount > 0;

return Container(
margin: const EdgeInsets.only(bottom: 8),

decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(20),

boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.035),
blurRadius: 14,
offset: const Offset(0, 5),
),
],
),

child: Material(
color: Colors.transparent,

child: InkWell(
borderRadius: BorderRadius.circular(20),
onTap: onTap,

child: Padding(
padding: const EdgeInsets.symmetric(
horizontal: 14,
vertical: 12,
),

child: Row(
children: [
_Avatar(user: user),

const SizedBox(width: 13),

Expanded(
child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [
Text(
user.name,
maxLines: 1,
overflow:
TextOverflow.ellipsis,

style: TextStyle(
color: Colors.black87,
fontWeight: hasUnread
? FontWeight.w800
    : FontWeight.w700,
fontSize: 16,
),
),

const SizedBox(height: 5),

Text(
lastMessage.isEmpty
? user.about
    : lastMessage,

maxLines: 1,
overflow:
TextOverflow.ellipsis,

style: TextStyle(
color: hasUnread
? Colors.black87
    : Colors.grey.shade600,
fontSize: 13,
fontWeight: hasUnread
? FontWeight.w600
    : FontWeight.w400,
),
),
],
),
),

const SizedBox(width: 8),

Column(
crossAxisAlignment:
CrossAxisAlignment.end,

children: [
if (lastMessageTime != null)
Text(
_formatTime(
lastMessageTime!,
),

style: TextStyle(
fontSize: 11,
fontWeight: hasUnread
? FontWeight.w800
    : FontWeight.w500,
color: hasUnread
? primary
    : Colors.grey,
),
),

const SizedBox(height: 7),

if (hasUnread)
Container(
constraints:
const BoxConstraints(
minWidth: 23,
minHeight: 23,
),

padding:
const EdgeInsets.symmetric(
horizontal: 6,
),

decoration: BoxDecoration(
color: primary,
shape: BoxShape.circle,
),

alignment: Alignment.center,

child: Text(
unreadCount > 99
? '99+'
    : '$unreadCount',

style: const TextStyle(
color: Colors.white,
fontSize: 10.5,
fontWeight:
FontWeight.w800,
),
),
),
],
),
],
),
),
),
),
);
}
}

class _PremiumPeopleTile extends StatelessWidget {
final UserModel user;
final VoidCallback onTap;

const _PremiumPeopleTile({
required this.user,
required this.onTap,
});

@override
Widget build(BuildContext context) {
return Container(
margin: const EdgeInsets.only(bottom: 8),

decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(20),

boxShadow: [
BoxShadow(
color: Colors.black.withOpacity(.025),
blurRadius: 10,
offset: const Offset(0, 3),
),
],
),

child: Material(
color: Colors.transparent,

child: ListTile(
onTap: onTap,

contentPadding:
const EdgeInsets.symmetric(
horizontal: 14,
vertical: 5,
),

leading: _Avatar(user: user),

title: Text(
user.name,
style: const TextStyle(
color: Colors.black87,
fontWeight: FontWeight.w700,
),
),

subtitle: Text(
user.isOnline
? 'Online'
    : 'Tap to start chatting',

style: TextStyle(
color: user.isOnline
? Colors.green
    : Colors.grey.shade600,
fontSize: 12,
),
),

trailing: const Icon(
Icons.chevron_right_rounded,
color: Colors.grey,
),
),
),
);
}
}

class _Avatar extends StatelessWidget {
final UserModel user;

const _Avatar({
required this.user,
});

@override
Widget build(BuildContext context) {
final letter = user.name.isNotEmpty
? user.name[0].toUpperCase()
    : '?';

final primary =
Theme.of(context).colorScheme.primary;

final secondary =
Theme.of(context).colorScheme.secondary;

return Stack(
children: [
Container(
width: 52,
height: 52,

decoration: BoxDecoration(
shape: BoxShape.circle,

gradient: LinearGradient(
colors: [
primary,
secondary,
],
),
),

alignment: Alignment.center,

child: Text(
letter,

style: const TextStyle(
color: Colors.white,
fontSize: 19,
fontWeight: FontWeight.w800,
),
),
),

if (user.isOnline)
Positioned(
right: 0,
bottom: 1,

child: Container(
width: 14,
height: 14,

decoration: BoxDecoration(
color: Colors.green,
shape: BoxShape.circle,

border: Border.all(
color: Colors.white,
width: 2.5,
),
),
),
),
],
);
}
}

String _formatTime(DateTime time) {
final now = DateTime.now();

if (now.year == time.year &&
now.month == time.month &&
now.day == time.day) {
final hour = time.hour == 0
? 12
    : time.hour > 12
? time.hour - 12
    : time.hour;

final minute =
time.minute.toString().padLeft(2, '0');

final period =
time.hour >= 12 ? 'PM' : 'AM';

return '$hour:$minute $period';
}

return '${time.day}/${time.month}';
}

