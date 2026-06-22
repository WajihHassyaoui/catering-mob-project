import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as nodemailer from 'nodemailer';

@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);
  private transporter: nodemailer.Transporter | null = null;

  constructor(private readonly config: ConfigService) {
    const host = this.config.get<string>('SMTP_HOST');
    const port = this.config.get<number>('SMTP_PORT');
    const user = this.config.get<string>('SMTP_USER');
    const pass = this.config.get<string>('SMTP_PASS');

    if (host && port && user && pass) {
      this.transporter = nodemailer.createTransport({
        host,
        port,
        secure: port === 465, // true for 465, false for other ports
        auth: {
          user,
          pass,
        },
      });
      this.logger.log('SMTP Email Transporter initialized successfully.');
    } else {
      this.logger.warn(
        'SMTP environment variables (SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS) are missing. EmailService will fallback to logging to the console.',
      );
    }
  }

  async sendPasswordResetEmail(to: string, temporaryPassword: string): Promise<void> {
    const subject = 'Your Temporary Password - Platter Catering';
    const text = `Hello,\n\nA password reset was requested for your account.\n\nYour new temporary password is:\n\n${temporaryPassword}\n\nPlease log in and update your password immediately.\n\nBest regards,\nPlatter Catering Team`;
    const html = `
      <div style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; border: 1px solid #ddd; border-radius: 8px; padding: 20px;">
        <h2 style="color: #4A5D4E; border-bottom: 1px solid #eee; padding-bottom: 10px;">Password Reset Request</h2>
        <p>Hello,</p>
        <p>A password reset was requested for your Platter Catering account.</p>
        <p>Your new temporary password is:</p>
        <div style="background-color: #F7F5F0; border: 1px solid #E3DFD5; border-radius: 6px; padding: 15px; font-size: 18px; font-family: monospace; font-weight: bold; text-align: center; letter-spacing: 1px; color: #4A5D4E; margin: 20px 0;">
          ${temporaryPassword}
        </div>
        <p style="color: #D93838; font-weight: bold;">Please log in using this temporary password and update your password immediately in your profile settings.</p>
        <p>Best regards,<br/><strong>Platter Catering Team</strong></p>
      </div>
    `;

    if (this.transporter) {
      try {
        const from = this.config.get<string>('SMTP_FROM', '"Platter Catering" <no-reply@plattercatering.com>');
        await this.transporter.sendMail({
          from,
          to,
          subject,
          text,
          html,
        });
        this.logger.log(`Password reset email successfully sent to: ${to}`);
      } catch (error) {
        this.logger.error(`Failed to send password reset email to ${to}: ${(error as Error).message}`, (error as Error).stack);
      }
    } else {
      this.logger.log(`
======================================================================
[MOCK EMAIL DISPATCH]
To: ${to}
Subject: ${subject}
----------------------------------------------------------------------
${text}
======================================================================
      `);
    }
  }
}
