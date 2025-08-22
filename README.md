# Portfolio Generator - AI-Powered Portfolio Creation Platform

A modern web application that leverages AI to help users create personalized portfolios based on their projects and ideas. Built with Flutter Web, Firebase, and Groq AI.

## 🌐 Live Demo

**Try it now:** [https://ideation-9a4c5.web.app](https://ideation-9a4c5.web.app)

## ✨ Features

### 🤖 AI-Powered Portfolio Generation
- **Smart Analysis**: AI analyzes your projects and ideas to suggest optimal portfolio structure
- **Intelligent Recommendations**: Get personalized section suggestions based on your field and expertise level
- **Content Strategy**: AI provides content focus and storytelling approaches

### 🎨 Interactive Customization
- **Full-Screen Customizer**: Modern, intuitive interface for portfolio customization
- **Section Management**: Select, edit, and organize portfolio sections
- **Real-time Preview**: See changes instantly as you customize

### 📱 Modern User Experience
- **Responsive Design**: Works seamlessly on desktop and mobile
- **Real-time Collaboration**: Save and share your portfolios
- **Export Functionality**: Download your portfolio data for backup or sharing

### 🔧 Technical Excellence
- **Cross-Platform**: Built with Flutter for web deployment
- **Cloud Integration**: Firebase for authentication, database, and hosting
- **AI Integration**: Groq API for intelligent portfolio suggestions

## 🛠️ Tech Stack

### Frontend
- **Framework**: Flutter Web
- **State Management**: Provider Pattern
- **UI Components**: Material Design 3
- **Routing**: Go Router

### Backend
- **Platform**: Vercel Serverless Functions
- **AI Service**: Groq API (Llama 3.3 70B)
- **Database**: Firebase Firestore
- **Authentication**: Firebase Auth
- **Hosting**: Firebase Hosting

### Development Tools
- **Version Control**: Git
- **Package Management**: pub.dev
- **Build System**: Flutter CLI

## 🚀 Key Achievements

### Product Development
- ✅ **Complete MVP**: From concept to live deployment
- ✅ **AI Integration**: Seamless AI-powered portfolio suggestions
- ✅ **User Experience**: Intuitive full-screen customization interface
- ✅ **Data Management**: Real-time synchronization with Firebase

### Technical Implementation
- ✅ **Cross-Platform**: Single codebase for web deployment
- ✅ **Scalable Architecture**: Serverless backend with cloud database
- ✅ **Modern UI/UX**: Responsive design with Material Design 3
- ✅ **Error Handling**: Robust error management and user feedback

### Performance & Quality
- ✅ **Fast Loading**: Optimized for web performance
- ✅ **Real-time Updates**: Live data synchronization
- ✅ **Mobile Responsive**: Works on all device sizes
- ✅ **Accessibility**: Built with accessibility best practices

## 📸 Screenshots

### Main Interface
![Main Interface](screenshots/main-interface.png)

### AI Suggestions
![AI Suggestions](screenshots/ai-suggestions.png)

### Portfolio Customizer
![Portfolio Customizer](screenshots/portfolio-customizer.png)

### Generated Portfolio
![Generated Portfolio](screenshots/generated-portfolio.png)

## 🏃‍♂️ Getting Started

### Prerequisites
- Flutter SDK (3.0 or higher)
- Firebase project
- Groq API key

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/portfolio-generator.git
   cd portfolio-generator
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a Firebase project
   - Enable Firestore, Authentication, and Hosting
   - Add your Firebase configuration to `lib/firebase_options.dart`

4. **Configure AI Service**
   - Get a Groq API key from [groq.com](https://groq.com)
   - Add your API key to the backend environment variables

5. **Run the application**
   ```bash
   flutter run -d chrome
   ```

### Deployment

1. **Build for production**
   ```bash
   flutter build web
   ```

2. **Deploy to Firebase**
   ```bash
   firebase deploy --only hosting
   ```

## 🏗️ Project Structure

```
lib/
├── config/           # App configuration
├── controllers/      # Business logic controllers
├── models/          # Data models
├── providers/       # State management
├── repositories/    # Data access layer
├── screens/         # UI screens
├── services/        # External services (AI, Firebase)
├── utils/           # Utility functions
└── widgets/         # Reusable UI components

backend-only/
├── api/
│   └── groq/        # AI service endpoints
└── vercel.json      # Vercel configuration
```

## 🤝 Contributing

We welcome contributions! Please feel free to submit a Pull Request.

### Development Workflow
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Flutter Team** for the amazing cross-platform framework
- **Firebase** for the comprehensive backend services
- **Groq** for the powerful AI capabilities
- **Material Design** for the beautiful UI components

## 📞 Contact

- **Project Link**: [https://github.com/yourusername/portfolio-generator](https://github.com/yourusername/portfolio-generator)
- **Live Demo**: [https://ideation-9a4c5.web.app](https://ideation-9a4c5.web.app)

---

**Built with ❤️ using Flutter, Firebase, and AI**
