<!-- This landing page uses HTML for its layout and rendered h1. -->
<!-- markdownlint-disable MD013 MD033 MD041 -->
<style>
.hero {
  text-align: center;
  margin-top: 2rem;
}
.features {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 1.5rem;
  margin-top: 2rem;
}
.feature {
  max-width: 200px;
  text-align: center;
}
.feature img {
  width: 100%;
  border-radius: 8px;
  box-shadow: 0 4px 6px rgba(0,0,0,0.1);
}
table.gallery img {
  width: 250px;
  border-radius: 8px;
  box-shadow: 0 4px 6px rgba(0,0,0,0.1);
}
</style>

<div class="hero">
  <h1>Cookle</h1>
  <p>Keep your favorite recipes and cooking memories together.</p>
  <p>
    <a href="https://apps.apple.com/app/id6483363226">
      <img src="https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/en-us?releaseDate=1717113600" alt="Download on the App Store" width="160">
    </a>
  </p>
</div>

Save your recipes, follow their cooking steps, and record what you made in your
cooking diary. Find a familiar meal or return to a recipe you want to cook again.

<div class="features">
  <div class="feature">
    <img src="https://raw.githubusercontent.com/muhiro12/Cookle/main/.Resources/SpaghettiCarbonara1.png" alt="Recipe Example">
    <p>Create and manage recipes with photos and detailed steps.</p>
  </div>
  <div class="feature">
    <img src="https://raw.githubusercontent.com/muhiro12/Cookle/main/.Resources/Pancakes1.png" alt="Quick Search">
    <p>Organize with categories and quickly search by keywords.</p>
  </div>
  <div class="feature">
    <img src="https://raw.githubusercontent.com/muhiro12/Cookle/main/.Resources/BeefStew1.png" alt="Diary">
    <p>Record your cooking experiences in the built‑in diary.</p>
  </div>
</div>

## More Features

- Read recipes with the display awake on iPhone or iPad. On Apple Watch,
  swipe between ingredients, steps, and notes in recently opened recipes.
- Open recipes and your cooking diary from widgets and App Shortcuts.
- Export your recipes, diary, and photos to a file, and import it again in
  Settings on this or another device.
- An optional subscription enables iCloud sync and removes advertisements.

## Accessibility

- Cookle uses standard SwiftUI controls, lists, forms, and navigation where
  possible so VoiceOver and Dynamic Type can follow system behavior.
- Recipe, diary, photo, notification, widget, and Watch surfaces use
  descriptive text labels for their primary actions.
- Widget content that may reveal recipe or diary details is marked privacy
  sensitive for supported system contexts.
- The app avoids color-only meaning for core cooking, diary, and data-management
  actions.

## Screenshots

<table class="gallery">
<tr>
<td><img src="https://github.com/user-attachments/assets/d1d874c5-b2d9-4342-873e-7efdfa88e865" alt="iPhone screenshot 1"></td>
<td><img src="https://github.com/user-attachments/assets/ae8f05e2-5fe6-4123-a049-f56799ccc759" alt="iPhone screenshot 2"></td>
<td><img src="https://github.com/user-attachments/assets/ace07047-2005-4dd3-8dce-f3d694832e83" alt="iPhone screenshot 3"></td>
</tr>
<tr>
<td><img src="https://github.com/user-attachments/assets/9fd3da4b-3739-4ac5-b581-48adbbbb7143" alt="iPad screenshot 1"></td>
<td><img src="https://github.com/user-attachments/assets/1b5364d0-75a8-4f44-9fa4-0b529fdef5f5" alt="iPad screenshot 2"></td>
<td><img src="https://github.com/user-attachments/assets/e1e6aac3-8563-4560-be5d-ef473bf63e10" alt="iPad screenshot 3"></td>
</tr>
</table>

## Support and Privacy

Read the [privacy policy](privacy.html) for information about stored data,
iCloud, advertising, and deletion. For questions about Cookle,
[contact the developer](https://twitter.com/muhiro_12).
