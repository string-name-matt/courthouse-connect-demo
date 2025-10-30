import 'dart:math';

class GreetingService {
  static final List<String> initialGreetings = [
    "Hey, \$NAME! I'm Courtney. What can I help you find today?",
    "Hello \$NAME, I'm your friendly AI for Courthouse! Ask me anything.",
    "Hi \$NAME! Ready to explore? Let me know what you need!",
    "How's it going, \$NAME? Let’s tackle your questions one by one!",
    "👋 What’s up, \$NAME? I’m Courtney and I’m here to help!",
    "Hey there, \$NAME! I’m Courtney, your friendly AI assistant.",
    "How can I assist you today, \$NAME?",
    "Got a question? I’m here to help, \$NAME! What can I do for you?",
    "📣 Attention \$NAME! Courtney reporting for duty.",
    "Heya \$NAME! I'm fueled by coffee and data — what’s up?",
    "Good to see you, \$NAME! What are we searching for today?",
    "🙌 You've got questions? I've got… probably some answers. Fire away, \$NAME!",
    "Welcome back, \$NAME! Courtney is standing by and ready to assist.",
    "Hi \$NAME! I’ll try not to sound too robotic today — promise.",
    "👀 Looking for something, \$NAME? Let's track it down together.",
    "Hey \$NAME! Don’t worry, I’ve memorized *most* of the Courthouse secrets."
  ];

  static final List<String> searchGreetings = [
    "\$NAME, here’s what I found. See if it answers your question!",
    "Alright \$NAME, I dug through the database—take a look below!",
    "Okay \$NAME, these articles might match what you’re after.",
    "All done searching, \$NAME! Hope these help!",
    "📂 Here’s your results, \$NAME. Let me know if you need more!",
    "If these results aren't what you were looking for, it's Drew's fault.",
    "Here are the closest matches, \$NAME. Let me know if you need more.",
    "🎯 Nailed it, \$NAME. Or at least got close. Check these out.",
    "Found a few gems for you, \$NAME. Polished and ready.",
    "📚 I dove into the archives, \$NAME — here’s the treasure.",
    "Okay \$NAME, I looked everywhere. Even under the treadmill.",
    "🧐 Here's what I found after some detective work, \$NAME.",
    "🗂️ Your results, \$NAME — filed, sorted, and ready to go.",
    "🤖 Calculations complete, \$NAME! Here's your data dump.",
    "Pulled these from the vault, \$NAME. Hope they're useful!",
    "Honestly, \$NAME, I’m pretty proud of this one. Take a look!"
  ];

  static final List<String> searchingGreetings = [
    "Searching, please hold on...",
    "One sec, I'm checking my notes...",
    "Hold tight, I'm searching the archives!",
    "Just a moment, pulling up some info...",
    "🧐 Let me think... searching now!",
    "Give me a sec, I'm flipping through the files...",
    "Searching high and low for you...",
    "🌀 Fetching the best matches, hang tight!",
    "Crunching the data, be right with you...",
    "🔍 I'm on it! Let's find something useful...",
    "Beep boop... scanning the system for answers...",
    "Checking with the front desk... just kidding, it's all me.",
    "Scanning... scanning... scanning...",
    "⏳ Good things take time, I'm searching now!",
    "I’m rummaging through the digital filing cabinet...",
    "Looking under the couch cushions for answers...",
    "✨ Magic in progress... please hold."
  ];

  static final List<String> clearSearchGreetings = [
    "Yeah, I didn't like that search either.",
    "Whew, glad you cleared that one.",
    "Starting fresh, I like it.",
    "That’s okay, we all change our minds sometimes.",
    "No worries! Let’s try again.",
    "All cleared! Ready when you are.",
    "I didn’t like those results either, honestly.",
    "Poof! Gone. What next?",
    "Hit me with a new one when you're ready.",
    "Okay, let's pretend that search never happened.",
    "Search reset! Back to square one.",
    "Wiping the slate clean. What’s next?"
  ];

  static String randomClearSearchGreeting() {
    final random = Random();
    return clearSearchGreetings[random.nextInt(clearSearchGreetings.length)];
  }

  static String randomInitialGreeting(String userName) {
    final random = Random();
    final greeting = initialGreetings[random.nextInt(initialGreetings.length)];
    return greeting.replaceAll('\$NAME', userName);
  }

  static String randomSearchGreeting(String userName) {
    final random = Random();
    final greeting = searchGreetings[random.nextInt(searchGreetings.length)];
    return greeting.replaceAll('\$NAME', userName);
  }

  static String randomSearchingGreeting() {
    final random = Random();
    return searchingGreetings[random.nextInt(searchingGreetings.length)];
  }
}
