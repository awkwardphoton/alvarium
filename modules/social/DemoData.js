.pragma library
var profiles = [
  {
    "handle": "you",
    "name": "You",
    "initials": "Y",
    "bio": "Building a desktop that feels like home. Here for thoughtful design, tiny details, and good conversations.",
    "location": "Your little corner of the internet",
    "joined": "October 2026",
    "followers": 128,
    "accent": "#d9c7ee",
    "banner": "desktop"
  },
  {
    "handle": "maya",
    "name": "Maya Chen",
    "initials": "MC",
    "bio": "Interface designer. Collector of soft colors and small moments. Currently making my desktop a little more human.",
    "location": "London, UK",
    "joined": "August 2026",
    "followers": 1240,
    "accent": "#ddc5d3",
    "banner": "shapes"
  },
  {
    "handle": "arivera",
    "name": "Alex Rivera",
    "initials": "AR",
    "bio": "QML tinkerer / Linux enthusiast. Learning in public, one spring animation at a time.",
    "location": "Barcelona, Spain",
    "joined": "September 2026",
    "followers": 846,
    "accent": "#c5d7c1",
    "banner": "desktop"
  },
  {
    "handle": "noor",
    "name": "Noor Hassan",
    "initials": "NH",
    "bio": "Outside whenever possible. Inside making things. Sharing color palettes from the places I wander.",
    "location": "Edinburgh, Scotland",
    "joined": "August 2026",
    "followers": 2160,
    "accent": "#eed2b4",
    "banner": "landscape"
  },
  {
    "handle": "eli",
    "name": "Eli Park",
    "initials": "EP",
    "bio": "Creative coding, type, and playful little experiments. Everything is a work in progress.",
    "location": "Seoul, South Korea",
    "joined": "October 2026",
    "followers": 572,
    "accent": "#c4cee7",
    "banner": "shapes"
  },
  {
    "handle": "alvarium",
    "name": "Alvarium Community",
    "initials": "S",
    "bio": "A home for people making their own thing. Share your setup, ask a question, find your people.",
    "location": "Everywhere",
    "joined": "July 2026",
    "followers": 4820,
    "accent": "#d4c1ed",
    "banner": "desktop"
  }
];
var posts = [
  {
    "id": "1",
    "handle": "maya",
    "name": "Maya Chen",
    "initials": "MC",
    "time": "12 min",
    "topic": "Design",
    "body": "The little details make a desktop feel like home. Exploring softer shapes and quieter colors for my Alvarium setup today. What do you think of lavender dusk?",
    "likes": 24,
    "image": "desktop",
    "imageAlt": "Lavender desktop concept with a terminal and music widget",
    "replies": [
      {
        "handle": "arivera",
        "name": "Alex Rivera",
        "initials": "AR",
        "body": "The music card is so good. Would love to see how it animates!",
        "time": "8 min"
      },
      {
        "handle": "maya",
        "name": "Maya Chen",
        "initials": "MC",
        "body": "Still tuning the springs — I’ll share a little walkthrough soon.",
        "time": "5 min"
      }
    ],
    "liked": false,
    "saved": false,
    "following": true
  },
  {
    "id": "2",
    "handle": "arivera",
    "name": "Alex Rivera",
    "initials": "AR",
    "time": "38 min",
    "topic": "Quickshell",
    "body": "Finally got my workspace transitions feeling right. A little spring motion goes a long way. What are you building this weekend?",
    "likes": 18,
    "image": "",
    "imageAlt": "",
    "replies": [
      {
        "handle": "eli",
        "name": "Eli Park",
        "initials": "EP",
        "body": "A tiny color picker that lives in my panel. Scope creep is very real.",
        "time": "24 min"
      },
      {
        "handle": "you",
        "name": "You",
        "initials": "Y",
        "body": "This social app, apparently! Really enjoying building with QML.",
        "time": "18 min"
      }
    ],
    "liked": false,
    "saved": false,
    "following": false
  },
  {
    "id": "3",
    "handle": "alvarium",
    "name": "Alvarium Community",
    "initials": "S",
    "time": "2 hr",
    "topic": "Community",
    "body": "A space for the things you make, the ideas you have, and the people who inspire you. Welcome to your corner of Alvarium. Introduce yourself below 👋",
    "likes": 86,
    "image": "",
    "imageAlt": "",
    "replies": [
      {
        "handle": "noor",
        "name": "Noor Hassan",
        "initials": "NH",
        "body": "Hello! Here for the wallpapers and the lovely people.",
        "time": "1 hr"
      },
      {
        "handle": "maya",
        "name": "Maya Chen",
        "initials": "MC",
        "body": "Designer by day, desktop perfectionist by night. Happy to be here.",
        "time": "52 min"
      }
    ],
    "liked": false,
    "saved": false,
    "following": true
  },
  {
    "id": "demo-walk",
    "handle": "noor",
    "name": "Noor Hassan",
    "initials": "NH",
    "time": "3 hr",
    "topic": "Photography",
    "body": "Stepped away from the screen for a while. Came back with a full camera roll and a new color palette. Sometimes the best inspiration is outside.",
    "likes": 132,
    "image": "landscape",
    "imageAlt": "Illustrated sunset over layered green hills and a winding river",
    "replies": [
      {
        "handle": "maya",
        "name": "Maya Chen",
        "initials": "MC",
        "body": "Those sage greens with the peach sky. Instant palette inspiration.",
        "time": "2 hr"
      },
      {
        "handle": "noor",
        "name": "Noor Hassan",
        "initials": "NH",
        "body": "Exactly what I was thinking! Soft contrast everywhere.",
        "time": "2 hr"
      }
    ],
    "liked": false,
    "saved": true,
    "following": true
  },
  {
    "id": "demo-shapes",
    "handle": "eli",
    "name": "Eli Park",
    "initials": "EP",
    "time": "4 hr",
    "topic": "Design",
    "body": "Today’s exercise: make a few shapes, don’t overthink it. Keeping this one as a reminder that play belongs in the process.",
    "likes": 47,
    "image": "shapes",
    "imageAlt": "A study of lavender, rose and sage geometric shapes",
    "replies": [
      {
        "handle": "arivera",
        "name": "Alex Rivera",
        "initials": "AR",
        "body": "The asymmetric star needs to be a loading indicator.",
        "time": "3 hr"
      }
    ],
    "liked": false,
    "saved": false,
    "following": false
  },
  {
    "id": "demo-you",
    "handle": "you",
    "name": "You",
    "initials": "Y",
    "time": "Yesterday",
    "topic": "Community",
    "body": "Starting a little collection of things that make my desktop feel like mine. First up: softer corners, fewer distractions, and a place to share what I’m making.",
    "likes": 12,
    "image": "desktop",
    "imageAlt": "A sample Alvarium desktop in lavender dusk",
    "replies": [
      {
        "handle": "maya",
        "name": "Maya Chen",
        "initials": "MC",
        "body": "Welcome to the rabbit hole. It’s lovely here.",
        "time": "Yesterday"
      },
      {
        "handle": "eli",
        "name": "Eli Park",
        "initials": "EP",
        "body": "The fewer distractions part is the hardest feature to ship.",
        "time": "Yesterday"
      }
    ],
    "liked": false,
    "saved": false,
    "following": false
  },
  {
    "id": "demo-question",
    "handle": "arivera",
    "name": "Alex Rivera",
    "initials": "AR",
    "time": "Yesterday",
    "topic": "Quickshell",
    "body": "Tiny QML tip: keep your state in one place and let your components emit signals. Future you will thank present you when the prototype needs a real API.",
    "likes": 63,
    "image": "",
    "imageAlt": "",
    "replies": [
      {
        "handle": "you",
        "name": "You",
        "initials": "Y",
        "body": "Already finding this useful for the post cards. Thank you!",
        "time": "Yesterday"
      }
    ],
    "liked": false,
    "saved": false,
    "following": false
  },
  {
    "id": "demo-weekend",
    "handle": "noor",
    "name": "Noor Hassan",
    "initials": "NH",
    "time": "Yesterday",
    "topic": "Community",
    "body": "Weekend check-in: one thing you made, one thing you learned, one thing you’re looking forward to. Small wins count.",
    "likes": 29,
    "image": "",
    "imageAlt": "",
    "replies": [
      {
        "handle": "eli",
        "name": "Eli Park",
        "initials": "EP",
        "body": "Made a shape study, learned to stop tweaking it, looking forward to coffee.",
        "time": "Yesterday"
      }
    ],
    "liked": false,
    "saved": false,
    "following": true
  }
];
var conversations = [
    {handle: "maya", unread: 2, messages: [
        {from: "maya", body: "Hey! Saw your first post. Welcome to Alvarium ✨", time: "09:12"},
        {from: "you", body: "Thank you! Your color studies are giving me so many ideas.", time: "09:15"},
        {from: "maya", body: "Here’s the shape board I was working on. Thinking of turning these into a little widget set.", image: "shapes", imageAlt: "A pastel geometric shape study", time: "09:18"},
        {from: "maya", body: "Which shape would you pick for a music widget?", time: "09:19"}
    ]},
    {handle: "arivera", unread: 0, messages: [
        {from: "you", body: "Got a screenshot of your current setup?", time: "Yesterday"},
        {from: "arivera", body: "Of course! Still a work in progress, but I like where it’s going.", image: "desktop", imageAlt: "Lavender desktop concept", time: "Yesterday"},
        {from: "you", body: "That’s such a nice balance. Love the little music card.", time: "Yesterday"}
    ]},
    {handle: "noor", unread: 1, messages: [
        {from: "noor", body: "Thought you might like this one for a wallpaper. The colors felt very Alvarium.", image: "landscape", imageAlt: "Sunset over green hills", time: "08:42"}
    ]}
];
