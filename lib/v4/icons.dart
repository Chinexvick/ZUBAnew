import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Zualingo's own icon set: 24px grid, 1.8px rounded strokes, a filled twin for active nav states.
/// `C` in a path body is replaced by the icon colour, `W` by the cut-out colour.
const _i = <String, String>{
  // nav, outline
  'home': '<path d="M3.6 10.4 12 3.7l8.4 6.7V19a1.7 1.7 0 0 1-1.7 1.7H15v-5.2a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v5.2H5.3A1.7 1.7 0 0 1 3.6 19z"/>',
  'explore': '<circle cx="12" cy="12" r="8.6"/><path d="M15.6 8.4 13.4 13.4 8.4 15.6 10.6 10.6z"/>',
  'nuru': '<path d="M12 5.2V3.1"/><circle cx="12" cy="2.6" r=".6" fill="C"/><rect x="3.4" y="5.4" width="17.2" height="13.8" rx="6"/><rect x="8" y="10" width="2.2" height="4" rx="1.1" fill="C" stroke="none"/><rect x="13.8" y="10" width="2.2" height="4" rx="1.1" fill="C" stroke="none"/>',
  'learn': '<path d="M12 6.6C10 5.1 7 4.6 3.5 5.1v13.2c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5.1C17 4.6 14 5.1 12 6.6z"/><path d="M12 6.6v13.2"/>',
  'games': '<path d="M7.6 7.8h8.8a4.6 4.6 0 0 1 4.5 5.5l-.7 3.4a2.2 2.2 0 0 1-3.7 1.1L14.6 16H9.4l-1.9 1.8a2.2 2.2 0 0 1-3.7-1.1l-.7-3.4a4.6 4.6 0 0 1 4.5-5.5z"/><path d="M7.7 10.6v3.2M6.1 12.2h3.2"/><circle cx="15.9" cy="11.3" r=".9" fill="C" stroke="none"/><circle cx="17.6" cy="13.4" r=".9" fill="C" stroke="none"/>',
  'more': '<rect x="3.8" y="3.8" width="7" height="7" rx="2.2"/><rect x="13.2" y="3.8" width="7" height="7" rx="3.5"/><rect x="3.8" y="13.2" width="7" height="7" rx="2.2"/><rect x="13.2" y="13.2" width="7" height="7" rx="2.2"/>',
  // nav, filled
  'home.f': '<path fill="C" d="M3.6 10.4 12 3.7l8.4 6.7V19a1.7 1.7 0 0 1-1.7 1.7H15v-5.2a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v5.2H5.3A1.7 1.7 0 0 1 3.6 19z"/>',
  'explore.f': '<circle cx="12" cy="12" r="8.6" fill="C"/><path fill="W" stroke="W" d="M15.6 8.4 13.4 13.4 8.4 15.6 10.6 10.6z"/>',
  'nuru.f': '<path d="M12 5.2V3.1"/><circle cx="12" cy="2.6" r=".6" fill="C"/><rect x="3.4" y="5.4" width="17.2" height="13.8" rx="6" fill="C"/><rect x="8" y="10" width="2.2" height="4" rx="1.1" fill="W" stroke="none"/><rect x="13.8" y="10" width="2.2" height="4" rx="1.1" fill="W" stroke="none"/>',
  'learn.f': '<path fill="C" d="M11.2 5.9C9.1 4.6 6.4 4.2 3.5 4.6c-.6.1-1 .6-1 1.2v12.3c0 .7.6 1.2 1.3 1.1 2.7-.4 5.2 0 7.4 1.1z"/><path fill="C" d="M12.8 5.9c2.1-1.3 4.8-1.7 7.7-1.3.6.1 1 .6 1 1.2v12.3c0 .7-.6 1.2-1.3 1.1-2.7-.4-5.2 0-7.4 1.1z"/>',
  'games.f': '<path fill="C" d="M7.6 7.8h8.8a4.6 4.6 0 0 1 4.5 5.5l-.7 3.4a2.2 2.2 0 0 1-3.7 1.1L14.6 16H9.4l-1.9 1.8a2.2 2.2 0 0 1-3.7-1.1l-.7-3.4a4.6 4.6 0 0 1 4.5-5.5z"/><path stroke="W" d="M7.7 10.6v3.2M6.1 12.2h3.2"/><circle cx="15.9" cy="11.3" r="1" fill="W" stroke="none"/><circle cx="17.6" cy="13.4" r="1" fill="W" stroke="none"/>',
  'more.f': '<rect x="3.8" y="3.8" width="7" height="7" rx="2.2" fill="C"/><rect x="13.2" y="3.8" width="7" height="7" rx="3.5" fill="C"/><rect x="3.8" y="13.2" width="7" height="7" rx="2.2" fill="C"/><rect x="13.2" y="13.2" width="7" height="7" rx="2.2" fill="C"/>',
  'user.f': '<circle cx="12" cy="8.4" r="4" fill="C"/><path fill="C" d="M4.6 20.2a7.4 7.4 0 0 1 14.8 0z"/>',
  // social
  'gift': '<rect x="3.6" y="8.4" width="16.8" height="4" rx="1.2"/><path d="M5.2 12.4v6.4a1.6 1.6 0 0 0 1.6 1.6h10.4a1.6 1.6 0 0 0 1.6-1.6v-6.4M12 8.4v12M12 8.4S10.8 3.8 8.3 4.3c-2 .4-1.6 3.4.6 4.1M12 8.4s1.2-4.6 3.7-4.1c2 .4 1.6 3.4-.6 4.1"/>',
  'gift.f': '<rect x="3.6" y="8.4" width="16.8" height="4" rx="1.2" fill="C"/><path fill="C" d="M5.2 12.4h13.6v6.4a1.6 1.6 0 0 1-1.6 1.6H6.8a1.6 1.6 0 0 1-1.6-1.6z"/><path stroke="W" d="M12 8.4v12"/><path d="M12 8.4S10.8 3.8 8.3 4.3c-2 .4-1.6 3.4.6 4.1M12 8.4s1.2-4.6 3.7-4.1c2 .4 1.6 3.4-.6 4.1"/>',
  'comment': '<path d="M20.4 11.6c0 4.3-3.8 7.8-8.4 7.8-1.2 0-2.3-.2-3.3-.6L4 20l1.3-3.8a7.4 7.4 0 0 1-1.7-4.6c0-4.3 3.8-7.8 8.4-7.8s8.4 3.5 8.4 7.8z"/>',
  'share': '<path d="M20.6 3.4 10.2 13.8M20.6 3.4l-6.6 17.2-3.8-6.8-6.8-3.8z"/>',
  'bookmark': '<path d="M6.4 3.8h11.2v16.6L12 16.6l-5.6 3.8z"/>',
  'bookmark.f': '<path fill="C" d="M6.4 3.8h11.2v16.6L12 16.6l-5.6 3.8z"/>',
  'heart.f': '<path fill="C" stroke="C" d="M12 20s-7.6-4.4-7.6-10.2A4.4 4.4 0 0 1 12 7.2a4.4 4.4 0 0 1 7.6 2.6C19.6 15.6 12 20 12 20z"/>',
  'dots': '<circle cx="5.6" cy="12" r="1.3" fill="C" stroke="none"/><circle cx="12" cy="12" r="1.3" fill="C" stroke="none"/><circle cx="18.4" cy="12" r="1.3" fill="C" stroke="none"/>',
  'camera': '<path d="M3.6 8.6a2 2 0 0 1 2-2h2.2l1.6-2.2h5.2l1.6 2.2h2.2a2 2 0 0 1 2 2v9.4a2 2 0 0 1-2 2H5.6a2 2 0 0 1-2-2z"/><circle cx="12" cy="13" r="3.6"/>',
  'image': '<rect x="3.6" y="4.4" width="16.8" height="15.2" rx="2.6"/><circle cx="9" cy="9.6" r="1.8"/><path d="m20.4 15.6-4.6-4.6-9.6 8.6"/>',
  'video': '<rect x="3" y="6" width="13.2" height="12" rx="2.6"/><path d="m16.2 10.2 4.8-2.8v9.2l-4.8-2.8z"/>',
  'send': '<path d="M4.2 12 20.4 4.2l-4.6 16.2-3.6-6.6z"/><path d="m12.2 13.8 8.2-9.6"/>',
  'close': '<path d="M6 6l12 12M18 6 6 18"/>',
  'edit': '<path d="M4.4 19.6h4l10.6-10.6a2.8 2.8 0 0 0-4-4L4.4 15.6z"/><path d="m13.6 6.4 4 4"/>',
  'settings': '<circle cx="12" cy="12" r="3"/><path d="M19.4 13.5a7.6 7.6 0 0 0 0-3l2-1.6-2-3.4-2.4.9a7.6 7.6 0 0 0-2.6-1.5L14 2.4h-4l-.4 2.5A7.6 7.6 0 0 0 7 6.4l-2.4-.9-2 3.4 2 1.6a7.6 7.6 0 0 0 0 3l-2 1.6 2 3.4 2.4-.9a7.6 7.6 0 0 0 2.6 1.5l.4 2.5h4l.4-2.5a7.6 7.6 0 0 0 2.6-1.5l2.4.9 2-3.4z"/>',
  'flight': '<path d="M10.4 13.6 3.6 11l1.2-1.6 7.4.8 4.4-4.6c.9-.9 2.6-1.1 3.2-.5s.4 2.3-.5 3.2l-4.6 4.4.8 7.4-1.6 1.2-2.6-6.8-3.2 3 .2 2.2-1.2 1.2-1.4-3-3-1.4 1.2-1.2 2.2.2z"/>',
  'hotel': '<path d="M3.6 19.6V5.6M3.6 15.4h16.8v4.2M20.4 15.4v-3.6a2.6 2.6 0 0 0-2.6-2.6h-7v6.2"/><circle cx="7.4" cy="11.4" r="2"/>',
  'trophy': '<path d="M7.6 4h8.8v4.6a4.4 4.4 0 0 1-8.8 0zM7.6 6H4.4c0 2.6 1.4 4 3.4 4.2M16.4 6h3.2c0 2.6-1.4 4-3.4 4.2M12 13v3.6M8.6 20.2h6.8l-.8-3.6H9.4z"/>',
  'logout': '<path d="M9.6 20.4H6a2 2 0 0 1-2-2V5.6a2 2 0 0 1 2-2h3.6M15.6 16.4 20 12l-4.4-4.4M20 12H9.6"/>',
  'trash': '<path d="M4.4 6.6h15.2M9.4 6.6V4.4h5.2v2.2M6.4 6.6l.9 12.6a1.6 1.6 0 0 0 1.6 1.4h6.2a1.6 1.6 0 0 0 1.6-1.4l.9-12.6"/>',
  'key': '<circle cx="8" cy="14.6" r="4"/><path d="m10.9 11.8 8.7-8.6M16.4 6.4l2.4 2.4M14 8.8l2 2"/>',
  'mail': '<rect x="3.2" y="5.4" width="17.6" height="13.2" rx="2.6"/><path d="m3.8 7 8.2 6 8.2-6"/>',
  'moon': '<path d="M20 14.4A8.4 8.4 0 0 1 9.6 4a8.4 8.4 0 1 0 10.4 10.4z"/>',
  'download': '<path d="M12 3.8v11.4M7.2 10.6l4.8 4.8 4.8-4.8M4.4 19.8h15.2"/>',
  'help': '<circle cx="12" cy="12" r="8.6"/><path d="M9.6 9.4a2.5 2.5 0 0 1 4.8.9c0 1.7-2.4 2.2-2.4 3.7"/><circle cx="12" cy="16.8" r=".9" fill="C" stroke="none"/>',
  'doc': '<path d="M6.4 3.4h7.8l4.4 4.4v12.8H6.4z"/><path d="M14 3.4v4.6h4.6M9.4 12.6h6M9.4 16h6"/>',
  'at': '<circle cx="12" cy="12" r="3.6"/><path d="M15.6 12v1.4a2.6 2.6 0 0 0 5.2 0V12a8.8 8.8 0 1 0-3.4 6.9"/>',
  'cal': '<rect x="3.6" y="5" width="16.8" height="15.4" rx="2.6"/><path d="M3.6 9.8h16.8M8.2 3v3.8M15.8 3v3.8"/>',
  'film': '<rect x="3.4" y="4.2" width="17.2" height="15.6" rx="2.6"/><path d="M7.6 4.2v15.6M16.4 4.2v15.6M3.4 9.4h4.2M3.4 14.6h4.2M16.4 9.4h4.2M16.4 14.6h4.2"/>',
  'scroll': '<path d="M7 4.2h11.2a2.2 2.2 0 0 1 0 4.4H16v9.4a2.2 2.2 0 0 1-2.2 2.2H5.8A2.2 2.2 0 0 1 3.6 18v-1.6h10"/><path d="M7 4.2a2.2 2.2 0 0 0-2.2 2.2v10M18.2 8.6H16M9 9.4h4M9 12.8h4"/>',
  'pot': '<path d="M4 10.4h16v4.4a5.2 5.2 0 0 1-5.2 5.2H9.2A5.2 5.2 0 0 1 4 14.8zM2.6 10.4h18.8M9 6.2c0-1.2 1-1.4 1-2.6M12.6 6.2c0-1.2 1-1.4 1-2.6"/>',
  'verified': '<path fill="C" stroke="none" d="m12 2.6 2.3 1.7 2.8-.2.9 2.7 2.4 1.5-.9 2.7.9 2.7-2.4 1.5-.9 2.7-2.8-.2L12 21.4l-2.3-1.7-2.8.2-.9-2.7-2.4-1.5.9-2.7-.9-2.7 2.4-1.5.9-2.7 2.8.2z"/><path stroke="W" stroke-width="2" d="m8.6 12.2 2.3 2.3 4.6-4.8"/>',
  'swap': '<path d="M4.4 8.6h14.4l-3.6-3.6M19.6 15.4H5.2l3.6 3.6"/>',
  'people': '<circle cx="9" cy="8.6" r="3.4"/><path d="M2.8 19.4a6.2 6.2 0 0 1 12.4 0M15.4 5.6a3.4 3.4 0 0 1 0 6.4M17.6 13.8a6.2 6.2 0 0 1 3.6 5.6"/>',
  'crown': '<path d="m3.6 7.6 4.4 4 4-6.2 4 6.2 4.4-4-1.8 10.8H5.4z"/>',
  'lightning': '<path d="M13.4 2.8 5.6 13.2h5.2l-1.2 8 7.8-10.4h-5.2z"/>',
  // ui
  'search': '<circle cx="11" cy="11" r="6.6"/><path d="m20 20-4.2-4.2"/>',
  'bell': '<path d="M6.2 16.4V11a5.8 5.8 0 0 1 11.6 0v5.4l1.5 1.8H4.7z"/><path d="M10 20.4a2.2 2.2 0 0 0 4 0"/>',
  'chat': '<path d="M4.2 11.6c0-4 3.5-7 7.8-7s7.8 3 7.8 7-3.5 7-7.8 7c-1 0-2-.2-2.9-.5L4.8 19.6l1.1-3.6a6.5 6.5 0 0 1-1.7-4.4z"/><path d="M8.6 11.6h.01M12 11.6h.01M15.4 11.6h.01" stroke-width="2.4"/>',
  'mic': '<rect x="9" y="3.4" width="6" height="11" rx="3"/><path d="M5.8 11.4a6.2 6.2 0 0 0 12.4 0M12 17.6v3"/>',
  'play': '<path fill="C" d="M8 5.6v12.8c0 .8.9 1.3 1.6.9l10-6.4c.6-.4.6-1.4 0-1.8l-10-6.4C8.9 4.3 8 4.8 8 5.6z"/>',
  'chev': '<path d="m9.5 5.5 6.5 6.5-6.5 6.5"/>',
  'back': '<path d="M14.5 5.5 8 12l6.5 6.5"/>',
  'down': '<path d="m6.5 9.5 5.5 5.5 5.5-5.5"/>',
  'star': '<path fill="C" stroke="none" d="m12 3.6 2.5 5.2 5.7.7-4.2 3.9 1.1 5.6L12 16.3 6.9 19l1.1-5.6-4.2-3.9 5.7-.7z"/>',
  'pin': '<path d="M12 21s-6.4-5.6-6.4-11A6.4 6.4 0 0 1 18.4 10c0 5.4-6.4 11-6.4 11z"/><circle cx="12" cy="10" r="2.3"/>',
  'flame': '<path fill="C" stroke="none" d="M12.6 2.8c.4 3-1.2 4.6-2.7 6.1C8.5 10.3 7 11.8 7 14.4a5 5 0 0 0 10 0c0-1.6-.6-3-1.4-4.1-.3 1.2-1 2-2 2.4.6-3.3-.2-7-1-9.9z"/>',
  'check': '<path d="m5 12.5 4.4 4.4L19 7.3"/>',
  'lock': '<rect x="5" y="10.6" width="14" height="10" rx="2.6"/><path d="M8.2 10.6V8a3.8 3.8 0 0 1 7.6 0v2.6"/>',
  'shield': '<path d="M12 3.4 5 6v5.4c0 4.4 3 8 7 9.2 4-1.2 7-4.8 7-9.2V6z"/><path d="m9 12 2.2 2.2L15.2 10"/>',
  'bolt': '<path fill="C" stroke="none" d="M13.4 2.8 5.6 13.2h5.2l-1.2 8 7.8-10.4h-5.2z"/>',
  'wifi': '<path d="M3.6 9.4a12.4 12.4 0 0 1 16.8 0M6.6 12.8a8 8 0 0 1 10.8 0M9.6 16.1a3.6 3.6 0 0 1 4.8 0"/><circle cx="12" cy="19.2" r="1" fill="C" stroke="none"/>',
  'phone': '<rect x="6.6" y="2.8" width="10.8" height="18.4" rx="2.8"/><path d="M10.6 18.2h2.8"/>',
  'tv': '<rect x="3.2" y="5.6" width="17.6" height="11.8" rx="2.6"/><path d="M8.4 20.6h7.2M9 2.8l3 2.8 3-2.8"/>',
  'drop': '<path d="M12 3.2s-6.2 6.6-6.2 11a6.2 6.2 0 0 0 12.4 0c0-4.4-6.2-11-6.2-11z"/>',
  'ball': '<circle cx="12" cy="12" r="8.6"/><path d="m12 7.8 3.4 2.4-1.3 4H9.9l-1.3-4zM12 3.4v4.4M20.2 9.6l-4.8.6M3.8 9.6l4.8.6M7 19l2.9-4.8M17 19l-2.9-4.8"/>',
  'globe': '<circle cx="12" cy="12" r="8.6"/><path d="M3.4 12h17.2M12 3.4c2.4 2.4 3.6 5.3 3.6 8.6s-1.2 6.2-3.6 8.6c-2.4-2.4-3.6-5.3-3.6-8.6S9.6 5.8 12 3.4z"/>',
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'heart': '<path d="M12 20s-7.6-4.4-7.6-10.2A4.4 4.4 0 0 1 12 7.2a4.4 4.4 0 0 1 7.6 2.6C19.6 15.6 12 20 12 20z"/>',
  'clock': '<circle cx="12" cy="12" r="8.6"/><path d="M12 7.6V12l3 2"/>',
  'spark': '<path fill="C" stroke="none" d="M12 2.8c.6 4.6 2.6 6.6 7.2 7.2-4.6.6-6.6 2.6-7.2 7.2-.6-4.6-2.6-6.6-7.2-7.2 4.6-.6 6.6-2.6 7.2-7.2zM18.4 15.2c.3 2 1.1 2.8 3.1 3.1-2 .3-2.8 1.1-3.1 3.1-.3-2-1.1-2.8-3.1-3.1 2-.3 2.8-1.1 3.1-3.1z"/>',
  'arrowr': '<path d="M5 12h14M13.5 6.5 19 12l-5.5 5.5"/>',
  'headset': '<path d="M4.6 14v-2a7.4 7.4 0 0 1 14.8 0v2"/><rect x="3.6" y="13.2" width="4.4" height="6.6" rx="2"/><rect x="16" y="13.2" width="4.4" height="6.6" rx="2"/>',
  'book': '<path d="M5.2 4.8A1.8 1.8 0 0 1 7 3h11.8v15H7a1.8 1.8 0 0 0-1.8 1.8z"/><path d="M5.2 19.8A1.8 1.8 0 0 0 7 21.6h11.8V18"/>',
  'dict': '<path d="M5.2 4.8A1.8 1.8 0 0 1 7 3h11.8v15H7a1.8 1.8 0 0 0-1.8 1.8z"/><path d="M5.2 19.8A1.8 1.8 0 0 0 7 21.6h11.8V18M9.4 12.4 11.6 7l2.2 5.4M10.1 10.8h3"/>',
  'drum': '<ellipse cx="12" cy="7" rx="7" ry="2.8"/><path d="M5 7v8.6c0 1.6 3.1 2.8 7 2.8s7-1.2 7-2.8V7M8 9.6l1.4 8.6M16 9.6l-1.4 8.6"/>',
  'target': '<circle cx="12" cy="12" r="8.6"/><circle cx="12" cy="12" r="4.6"/><circle cx="12" cy="12" r="1" fill="C"/>',
  'wallet': '<path d="M4 7.4A2.4 2.4 0 0 1 6.4 5h11.2v3.2"/><rect x="4" y="8.2" width="16" height="11.4" rx="2.6"/><path d="M15.6 13.9h1.6"/>',
  'receipt': '<path d="M6 3.4h12v17.2l-2.4-1.4-2.4 1.4-2.4-1.4-2.4 1.4L6 19.2z"/><path d="M9 8h6M9 11.6h6M9 15.2h3.4"/>',
  'filter': '<path d="M4 6.4h16M7 12h10M10.2 17.6h3.6"/>',
  'user': '<circle cx="12" cy="8.4" r="4"/><path d="M4.6 20.2a7.4 7.4 0 0 1 14.8 0"/>',
  'translate': '<path d="M4 5.6h9M8.5 3.6v2M6 5.6c.6 3.4 3 6.2 6.4 7.6M11 5.6c-.6 3.4-3 6.2-6.4 7.6M13 20.4l3.6-8.8 3.6 8.8M14.2 17.6h4.8"/>',
  'wave': '<path d="M4 10v4M8 7v10M12 4.6v14.8M16 7v10M20 10v4"/>',
  'eye': '<path d="M2.8 12S6.2 5.8 12 5.8 21.2 12 21.2 12 17.8 18.2 12 18.2 2.8 12 2.8 12z"/><circle cx="12" cy="12" r="2.8"/>',
  'copy': '<rect x="8" y="8" width="12" height="12" rx="2.6"/><path d="M16 8V6.6A2.6 2.6 0 0 0 13.4 4H6.6A2.6 2.6 0 0 0 4 6.6v6.8A2.6 2.6 0 0 0 6.6 16H8"/>',
};

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class ZIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  final Color cut;
  final double stroke;
  const ZIcon(this.name, {super.key, this.size = 22, this.color = const Color(0xFF14233A), this.cut = Colors.white, this.stroke = 1.8});

  @override
  Widget build(BuildContext context) {
    final body = (_i[name] ?? _i['spark']!).replaceAll('"C"', '"${_hex(color)}"').replaceAll('"W"', '"${_hex(cut)}"');
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="${_hex(color)}" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">$body</svg>';
    return SvgPicture.string(svg, width: size, height: size);
  }
}
