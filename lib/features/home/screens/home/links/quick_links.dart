// lib/features/home/models/quick_links.dart

import 'package:hugeicons/hugeicons.dart';

import '../../../models/quick_link_model.dart';

final List<QuickLink> quickLinks = [
  QuickLink(
    title: 'Courthouse Website',
    icon: HugeIcons.strokeRoundedWebDesign01,
    url: 'https://courthousefit.com/',
  ),
  QuickLink(
    title: 'Instructor Portal',
    icon: HugeIcons.strokeRoundedOnlineLearning01,
    url: 'https://employees.courthousefit.com/instructor-portal/',
  ),
  QuickLink(
    title: 'Employee Handbook',
    icon: HugeIcons.strokeRoundedNews,
    url: 'https://employees.courthousefit.com/emp-forms/employee-handbook/',
  ),
  QuickLink(
    title: 'Principal Financial',
    icon: HugeIcons.strokeRoundedCoinsDollar,
    url: 'https://www.principal.com/',
  ),
  QuickLink(
    title: 'Expense Path',
    icon: HugeIcons.strokeRoundedMoney01,
    url: 'https://www.expensepath.com/',
  ),
  QuickLink(
    title: 'iSolved',
    icon: HugeIcons.strokeRoundedUser,
    url: 'https://www.isolvedhcm.com/',
  ),
  QuickLink(
    title: 'Schedules',
    icon: HugeIcons.strokeRoundedTimeSchedule,
    url: 'https://courthousefit.com/class-schedules/',
  ),
  QuickLink(
    title: 'Event Calendar',
    icon: HugeIcons.strokeRoundedHotAirBalloon,
    url: 'https://employees.courthousefit.com/event-calendar/',
  ),
  QuickLink(
    title: 'Employee Store',
    icon: HugeIcons.strokeRoundedShoppingBag01,
    url: 'https://www.courthouseemployeestore.com/',
  ),
  QuickLink(
    title: 'Careers',
    icon: HugeIcons.strokeRoundedBriefcase01,
    url: 'https://courthousefit.com/careers/',
  ),

  QuickLink(
    title: 'Employee Directory',
    icon: HugeIcons.strokeRoundedAddressBook,
    screenIndex: 1, // Index of EmployeeDirectory in _buildScreens()
  ),
  // QuickLink(
  //   title: 'Help',
  //   icon: HugeIcons.strokeRoundedHelpCircle,
  //   url: 'https://www.example.com/help',
  // ),
];
