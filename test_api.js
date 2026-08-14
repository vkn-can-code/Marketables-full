const token = null;

fetch('https://themarketablestore.com/api/auth/login', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({ phoneNumber: '+911234567890', deviceId: 'web-device-test-2' })
})
.then(res => res.json())
.then(data => {
  console.log('Login Response:', data);
  if (data.token) {
    console.log('Attempting to fetch analytics with token...');
    fetch('https://themarketablestore.com/api/user/analytics', {
      headers: { 'Authorization': 'Bearer ' + data.token }
    })
    .then(r => r.text())
    .then(console.log);
  }
})
.catch(console.error);
