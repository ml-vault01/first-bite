# First Bite: World Recipes

An iPhone app for people who want to try food from around the world but don't know where to start. Tap a flag on the map, pick a beginner-friendly dish, and cook along with step-by-step help.

Built with SwiftUI. It runs on iOS 17 or later and keeps everything on the device (there's no server or account).

## What it does

- **Discover:** a world map with a flag for every cuisine, a "Start here" row that matches your skill level, time limit and budget, categories, and region lists. Every section has a **See all** button.
- **Recipes:** 24 dishes from 17 countries, each with photos you can swipe through, ingredients, directions, and a short note on where the dish comes from.
- **Cook Mode:** a full-screen, step-by-step view with big text, timers found automatically in the steps, read-aloud, and hands-free control. Say "next", "back", "repeat" or "timer", or use Siri ("Hey Siri, next step in First Bite").
- **Dietary needs:** turn on any mix of vegetarian, vegan, pescatarian, gluten-free, dairy-free, egg-free, nut-free, no pork, no shellfish, halal-friendly and kosher-friendly. Dishes are checked against their ingredient lists. This is a guide, not a guarantee, and the app says so.
- **Shopping list:** send a recipe's ingredients to a list in the Reminders app.
- **Plan to cook:** add a dish to Apple Calendar, with an alert. The event links back to the recipe.
- **Share a recipe:** people can add dishes from where they're from, with a story and photos (saved on the phone).
- **Profile:** a profile photo (or initials), cooked-dish count, and settings.
- **Widget:** a medium home-screen widget with a new "Dish of the day".

## Run it

You need a Mac with Xcode 26 or later.

1. Open `FirstBite.xcodeproj`.
2. Choose an iPhone simulator at the top, and press **Run** (⌘R).

That's all you need for the simulator.

### Run it on your own iPhone

The project is signed with its original owner's Apple Developer team and bundle ID, so Xcode will show a signing error until you change them.

1. Select the project in Xcode, then each target: **FirstBite** and **FirstBiteWidgetExtension**.
2. Under **Signing & Capabilities**, choose your own **Team**.
3. Change the **Bundle Identifier** to your own for both targets. The widget's ID must start with the app's ID plus `.widget` (for example `com.yourname.firstbite` and `com.yourname.firstbite.widget`).

### What needs a real iPhone

The simulator can't test these, so try them on a device:

- Voice commands ("next", "back") and Siri
- The microphone and speech permissions
- Adding a widget to the home screen with real data

## Project layout

```
FirstBite/            The app
  FirstBiteApp.swift  App entry point
  RootView.swift      Tabs and recipe links
  DiscoverView.swift  Map, Start here, categories, See all screens
  CookBookView.swift  Dishes grouped by region
  RecipeDetailView.swift  Recipe page
  CookModeView.swift, CookSession.swift  Step-by-step cooking
  VoiceCommandListener.swift, CookIntents.swift  Voice and Siri commands
  Diet.swift          Dietary checks from ingredient lists
  RecipeData.swift    The built-in recipes and cuisines
  ShareRecipeView.swift, CommunityStore.swift  Recipes people add
  ShoppingList.swift, MealPlanner.swift  Reminders and Calendar
  SettingsView.swift, AppState.swift  Profile and preferences
FirstBiteWidget/      The home-screen widget
```

## Notes

- **Photos** come from Wikimedia Commons and are used under their licenses. Credits for each photo are in the app under **Profile and settings → Photo credits**. Keep that screen if you ship the app.
- **Permissions:** the app asks for the microphone and speech recognition (voice commands), Reminders (shopping list), and Calendar (add events only). The descriptions are in the project's build settings.
- **Saved data** stays on the device: saved recipes, preferences, profile photo and shared recipes. Signing out clears it.
- **TestFlight:** version 1.0 (build 1). Each upload needs a higher build number.

## Ideas for what's next

- Accounts and cloud sync, so saves and shared recipes follow people between devices
- Shared recipes that everyone can see, with a way to report bad posts
- More cuisines, dishes and dietary tags
