# DaisyUI Plugin

Integrates DaisyUI component library with Tailwind CSS, providing beautiful UI components for your Jekyll sites.

## Features

- 🎨 **Component Library** - Access to 50+ UI components
- ⚙️ **Auto-Configuration** - Automatically configures Tailwind for DaisyUI
- 🎭 **Theme Support** - Multiple built-in themes
- 📦 **NPM Management** - Handles DaisyUI package installation
- 🔄 **Hot Reload** - Components update instantly

## Installation

```bash
hyde plugins market install hyde.daisyui
```

**Note:** Requires the Tailwind plugin to be installed.

## Usage

### Components Available

- Buttons, Cards, Modals, Alerts
- Forms, Inputs, Checkboxes, Radios
- Navigation, Menus, Tabs, Breadcrumbs
- Tables, Stats, Progress bars
- And 40+ more!

### In Your HTML

```html
<!-- Button -->
<button class="btn btn-primary">Click me</button>

<!-- Card -->
<div class="card w-96 bg-base-100 shadow-xl">
  <div class="card-body">
    <h2 class="card-title">Card title!</h2>
    <p>Card content here</p>
  </div>
</div>

<!-- Alert -->
<div class="alert alert-success">
  <span>Success message!</span>
</div>
```

### Themes

DaisyUI includes multiple themes. Set in your `tailwind.config.js`:

```javascript
module.exports = {
  // ...
  daisyui: {
    themes: ["light", "dark", "cupcake", "bumblebee", "emerald", "corporate"],
  },
  plugins: [require("daisyui")],
}
```

## Configuration

The plugin automatically:
- Installs DaisyUI via npm
- Updates your Tailwind configuration
- Rebuilds CSS when components are used

## Permissions

- `log` - Write to Hyde logs
- `events` - React to site events
- `storage` - Store configuration
- `ui` - Display installation status
- `http` - Download DaisyUI package
- `fs` - Update configuration files

## Documentation

Full DaisyUI documentation: https://daisyui.com

## License

MIT
