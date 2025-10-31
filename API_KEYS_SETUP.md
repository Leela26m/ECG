# API Keys Setup

## Important: Securing Your API Keys

This project uses external APIs that require authentication keys. **Never commit API keys to version control!**

## Setup Instructions

### 1. Create the API Keys File

Copy the template file and add your actual keys:

```bash
cp lib/config/api_keys.dart.template lib/config/api_keys.dart
```

### 2. Add Your Perplexity AI API Key

1. Get your API key from [Perplexity AI Settings](https://www.perplexity.ai/settings/api)
2. Open `lib/config/api_keys.dart`
3. Replace `'YOUR_PERPLEXITY_API_KEY_HERE'` with your actual API key

```dart
class ApiKeys {
  static const String perplexityApiKey = 'pplx-your-actual-key-here';
}
```

### 3. Verify .gitignore

Make sure `lib/config/api_keys.dart` is listed in `.gitignore`:

```
# API Keys and Secrets
lib/config/api_keys.dart
*.env
.env
```

## Features Using API Keys

### Perplexity AI
- **AI-Powered ECG Analysis**: Advanced cardiac event interpretation
- **Lifestyle Recommendations**: Personalized health advice based on ECG patterns
- **Medication Interaction Checks**: Drug-drug interaction warnings

## Security Best Practices

✅ **DO:**
- Keep API keys in `lib/config/api_keys.dart` (gitignored)
- Use the template file for reference
- Regenerate keys if accidentally exposed
- Use environment variables in production

❌ **DON'T:**
- Commit `api_keys.dart` to Git
- Share API keys in screenshots or documentation
- Hardcode keys directly in service files
- Push keys to public repositories

## GitHub Push Protection

GitHub will automatically block pushes containing exposed API keys. If you see an error like:

```
remote: - GITHUB PUSH PROTECTION
remote: - Push cannot contain secrets
```

This means you accidentally tried to commit an API key. Follow these steps:

1. Remove the key from the file or move it to `api_keys.dart`
2. Make sure `api_keys.dart` is in `.gitignore`
3. Amend your commit: `git commit --amend`
4. Force push (if needed): `git push --force`
5. **Regenerate the exposed API key immediately**

## Troubleshooting

### Error: "Cannot find 'ApiKeys'"

Make sure you've created `lib/config/api_keys.dart` from the template.

### Error: "Invalid API key"

1. Check that your key is correctly copied (no extra spaces)
2. Verify the key is active in your Perplexity AI account
3. Check for any billing or quota limits

## Production Deployment

For production apps, consider:
- Using environment variables
- Implementing a backend proxy for API calls
- Using Firebase Remote Config
- Implementing API key rotation
