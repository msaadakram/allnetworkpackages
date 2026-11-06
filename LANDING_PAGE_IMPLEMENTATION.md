# Nexora Purple E-commerce Landing Page - Flutter Implementation

## Overview
This document describes the implementation of a Flutter UI matching the purple-themed e-commerce landing page mockup (NEXORA brand).

## Files Created

### 1. `/home/ubuntu/pack/lib/landing_page.dart`
Main landing page implementation with the following sections:

#### Visual Elements
- **Background Gradient**: Soft purple-to-white gradient matching the reference image
  - Top-left: `#C6BECD` (light gray-purple)
  - Top-right: `#D4CBE6` (soft purple)
  - Bottom-center: `#EDE8F0` (off-white)
  - Bottom-right: `#F6F6F6` (white)

- **Purple Orbs**: Three subtle circular orbs in the background for depth
  - Large orb (280px): `#9C7FD3` at 30% opacity
  - Medium orb (240px): `#A185D0` at 25% opacity  
  - Large orb (300px): `#8F77CF` at 20% opacity

- **Hero Section**:
  - Brand icon (shopping bag) with purple gradient background
  - Headline "Define Your Style" with dark gray text (`#4B4B4B`)
  - Headline "Own Your World" with purple gradient text
    - Colors: `#9B7ED2` → `#A185D0` → `#9C7FD3` → `#8F77CF`

- **Featured Product Section**:
  - Left card showing product image placeholder with price badge (`₨ 2,999`)
  - Right cards showing product details (Luxury Luxe Sneakers, Classic Jeans)

- **"Where Comfort Meets Confidence" Card** (Our Mission):
  - Neumorphic surface with purple header
  - Contains our mission statement and feature icons

- **Feature Grid**:
  - 4 feature cards: Premium Materials, Sustainable Fashion, Modern Designs, Global Shipping

- **Newsletter Form**:
  - Email input field with Subscribe button

### 2. `/home/ubuntu/pack/lib/main_landing.dart`
Entry point for the landing page app with a simplified theme.

## Color Palette Extracted from Reference Image

| Element | Color | Notes |
|---------|-------|-------|
| Page background top | `#C6BECD` | Light gray-purple |
| Page background right | `#D4CBE6` | Soft purple |
| Page background bottom | `#F6F6F6` | White |
| Hero white section | `#F8F8F8` | Off-white |
| Primary purple (STYLE) | `#9B7ED2` | Main purple |
| Secondary purple | `#A185D0` | Lighter purple |
| Deep purple | `#8F77CF` | Darker purple |
| Text dark | `#4B4B4B` | Headline text |
| Text muted | `#60708A` | Body text |
| Badge background | `#6E56B9` | Dark purple |
| Chrome dots | `#0B1935` | Dark gray |

## Typography
- **Font Family**: Poppins (already configured in pubspec.yaml)
- **Hero Headlines**: 42px, FontWeight.w700, letterSpacing: -1.5
- **Section Titles**: 22-28px, bold
- **Body Text**: 14-15px

## Layout Structure
```
┌─────────────────────────────────────────────────────────┐
│ Browser-style dot row                                    │
├─────────────────────────────────────────────────────────┤
│ Hero: Logo + "Define Your Style"                         │
│         "Own Your World"                                │
├─────────────────────────────────────────────────────────┤
│ Featured Product Card + Info Cards                      │
├─────────────────────────────────────────────────────────┤
│ Explore Now Button                                      │
├─────────────────────────────────────────────────────────┤
│ "WHERE COMFORT"                                         │
│ "Meets Confidence"                                      │
│ Our Mission text + 3 feature icons                     │
├─────────────────────────────────────────────────────────┤
│ FEATURES                                                │
│ Curated Collections                                     │
│ 4 Feature Cards in Grid                                 │
├─────────────────────────────────────────────────────────┤
│ CONNECT                                                 │
│ "Stay in the Loop"                                      │
│ Newsletter form                                         │
└─────────────────────────────────────────────────────────┘
```

## Usage

To run the landing page app:

```bash
cd /home/ubuntu/pack
flutter run -t lib/main_landing.dart
```

## Notes
- The implementation reuses existing UI components from `premium_ui.dart` (NeumorphicSurface, GradientActionButton, etc.)
- The 920px max width constraint is maintained for content containers
- All colors use standard Flutter Material colors where possible
- The design is responsive and works on both mobile and tablet viewports