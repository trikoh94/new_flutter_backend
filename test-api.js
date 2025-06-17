const https = require('https');

function makeRequest(endpoint, data) {
  return new Promise((resolve, reject) => {
    const options = {
      hostname: 'ideation-hub-backend.vercel.app',
      path: `/api/groq/${endpoint}`,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Origin': 'https://ideation-9a4c5.web.app'
      }
    };

    const req = https.request(options, (res) => {
      let responseData = '';

      res.on('data', (chunk) => {
        responseData += chunk;
      });

      res.on('end', () => {
        console.log(`\nResponse for ${endpoint}:`);
        console.log('Status Code:', res.statusCode);
        console.log('Headers:', res.headers);
        try {
          const jsonResponse = JSON.parse(responseData);
          console.log('Response Data:', JSON.stringify(jsonResponse, null, 2));
          resolve(jsonResponse);
        } catch (error) {
          console.log('Raw Response:', responseData);
          reject(error);
        }
      });
    });

    req.on('error', (error) => {
      console.error('Error:', error);
      reject(error);
    });

    req.write(JSON.stringify(data));
    req.end();
  });
}

async function testAPIs() {
  try {
    console.log('\nTesting quick-ideas API...');
    await makeRequest('quick-ideas', {
      context: 'Generate a creative and innovative startup idea'
    });

    console.log('\nTesting enhance-idea API...');
    await makeRequest('enhance-idea', {
      idea: {
        id: 'test-id',
        title: 'Test Idea',
        description: 'A test idea description',
        tags: [],
        targetAudience: 'test users',
        features: [],
        challenges: [],
        marketOpportunity: ''
      }
    });

  } catch (error) {
    console.error('Test failed:', error);
  }
}

testAPIs();
