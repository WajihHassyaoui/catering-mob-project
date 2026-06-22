import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Post,
  Query,
  RawBodyRequest,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { Request } from 'express';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Public } from '../common/decorators/public.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { PaymentsService } from './payments.service';
import { CreatePaymentIntentDto, PaymentQueryDto, PaymentWebhookDto } from './dto/payment.dto';

@ApiTags('Payments')
@Controller('payments')
export class PaymentsController {
  constructor(private readonly payments: PaymentsService) {}

  @ApiBearerAuth()
  @Post('create-intent')
  @ApiOperation({ summary: 'Create a payment intent for an order or invoice' })
  createIntent(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreatePaymentIntentDto) {
    return this.payments.createIntent(user, dto);
  }

  @Public()
  @Post('webhook')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Payment provider webhook (signature-verified)' })
  webhook(
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-webhook-signature') signature: string,
    @Body() dto: PaymentWebhookDto,
  ) {
    const rawBody = req.rawBody?.toString('utf8') ?? JSON.stringify(req.body);
    return this.payments.handleWebhook(signature, rawBody, dto);
  }

  @ApiBearerAuth()
  @Get('me')
  @ApiOperation({ summary: 'List my payments' })
  listMine(@CurrentUser() user: AuthenticatedUser, @Query() query: PaymentQueryDto) {
    return this.payments.listMine(user, query);
  }
}

@ApiTags('Company · Payments')
@ApiBearerAuth()
@Controller('company/payments')
@UseGuards(RolesGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyPaymentsController {
  constructor(private readonly payments: PaymentsService) {}

  @Get()
  @ApiOperation({ summary: 'List company payments / transaction history' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: PaymentQueryDto) {
    return this.payments.listForCompany(user, query);
  }
}

@ApiTags('Admin · Payments')
@ApiBearerAuth()
@Controller('admin/payments')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminPaymentsController {
  constructor(private readonly payments: PaymentsService) {}

  @Get()
  @ApiOperation({ summary: 'List all platform payments' })
  list(@Query() query: PaymentQueryDto) {
    return this.payments.adminList(query);
  }
}
