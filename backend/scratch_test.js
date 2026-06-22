"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const core_1 = require("@nestjs/core");
const app_module_1 = require("./src/app.module");
const auth_service_1 = require("./src/auth/auth.service");
async function main() {
    console.log('Bootstrapping NestJS application context...');
    const app = await core_1.NestFactory.createApplicationContext(app_module_1.AppModule);
    const authService = app.get(auth_service_1.AuthService);
    try {
        const email = 'wajihhassyoui123@gmail.com';
        console.log(`Triggering password reset flow for: ${email}`);
        const result = await authService.forgotPassword(email);
        console.log('Success! Result payload:', result);
    }
    catch (error) {
        console.error('Password reset flow failed with error:', error);
    }
    finally {
        await app.close();
    }
}
main();
//# sourceMappingURL=scratch_test.js.map