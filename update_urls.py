import os
import re

app_state_path = 'mobile_flutter/lib/providers/app_state.dart'
auth_service_path = 'mobile_flutter/lib/services/auth_service.dart'

def replace_base_url(file_path, is_auth=False):
    with open(file_path, 'r') as f:
        content = f.read()
    
    api_suffix = '/api/auth' if is_auth else '/api'
    
    if 'kReleaseMode' not in content:
        if 'package:flutter/foundation.dart' not in content:
            content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'package:flutter/foundation.dart';")
    
    pattern = r"final String baseUrl = kIsWeb \? 'http://localhost:3001" + api_suffix + r"' : 'http://10\.0\.2\.2:3001" + api_suffix + r"';"
    replacement = f"final String baseUrl = kReleaseMode ? 'https://themarketablestore.com{api_suffix}' : (kIsWeb ? 'http://localhost:3001{api_suffix}' : 'http://10.0.2.2:3001{api_suffix}');"
    
    new_content = re.sub(pattern, replacement, content)
    
    with open(file_path, 'w') as f:
        f.write(new_content)

replace_base_url(app_state_path, False)
replace_base_url(auth_service_path, True)
