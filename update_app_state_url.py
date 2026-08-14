import re

app_state_path = 'mobile_flutter/lib/providers/app_state.dart'

with open(app_state_path, 'r') as f:
    content = f.read()

pattern = r"final String baseUrl = kReleaseMode \? 'https://themarketablestore\.com/api' : \(kIsWeb \? 'http://localhost:3001/api' : 'http://10\.0\.2\.2:3001/api'\);"
replacement = "final String baseUrl = 'https://themarketablestore.com/api';"

new_content = re.sub(pattern, replacement, content)

with open(app_state_path, 'w') as f:
    f.write(new_content)
