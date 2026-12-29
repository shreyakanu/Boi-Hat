import {
  Controller,
  Post,
  Get,
  Body,
  Param,
  Query,
  UseGuards,
  Req,
  Headers,
  ForbiddenException,
} from '@nestjs/common';
import { JwtAuthGuard } from '../../common/jwt-auth.guard';
import { RolesGuard } from '../../common/roles.guard';
import { Roles } from '../../common/roles.decorator';
import { CouriersService } from './couriers.service';
import {
  CreateParcelDto,
  CourierProvider,
  CourierParcelStatus,
  WeightBucket,
  Role,
} from '@boi-hat/shared-types';

@Controller('couriers')
export class CouriersController {
  constructor(private readonly couriersService: CouriersService) {}

  @UseGuards(JwtAuthGuard)
  @Post('parcels')
  async createParcel(@Req() req: any, @Body() dto: CreateParcelDto) {
    return this.couriersService.createParcel(req.user.id, dto);
  }

  @Get('track/:trackingId')
  async getTracking(@Param('trackingId') trackingId: string) {
    return this.couriersService.getParcelTracking(trackingId);
  }

  @UseGuards(JwtAuthGuard)
  @Get('order/:orderId')
  async getParcelByOrderId(@Param('orderId') orderId: string) {
    return this.couriersService.getParcelByOrderId(orderId);
  }

  @Get('estimate')
  async getEstimate(
    @Query('city') city?: string,
    @Query('weight') weight?: WeightBucket,
    @Query('provider') provider?: CourierProvider,
  ) {
    return this.couriersService.estimateDeliveryFee(city, weight, provider);
  }

  @Post('webhooks/pathao')
  async handlePathaoWebhook(@Body() payload: any, @Headers() headers: any) {
    return this.couriersService.handleWebhook('pathao', payload, headers);
  }

  @Post('webhooks/steadfast')
  async handleSteadfastWebhook(@Body() payload: any, @Headers() headers: any) {
    return this.couriersService.handleWebhook('steadfast', payload, headers);
  }

  @Post('webhooks/redx')
  async handleRedxWebhook(@Body() payload: any, @Headers() headers: any) {
    return this.couriersService.handleWebhook('redx', payload, headers);
  }

  @Post('webhooks/:provider')
  async handleGenericWebhook(
    @Param('provider') provider: string,
    @Body() payload: any,
    @Headers() headers: any,
  ) {
    return this.couriersService.handleWebhook(provider, payload, headers);
  }

  // Dev/staging simulation endpoint (disabled in production, admin-only otherwise)
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(Role.ADMIN)
  @Post('mock/simulate')
  async simulateCourierEvent(
    @Body()
    body: {
      tracking_id: string;
      status: CourierParcelStatus;
      location?: string;
      notes?: string;
    },
  ) {
    if (process.env.NODE_ENV === 'production') {
      throw new ForbiddenException('Courier simulator is disabled in production');
    }
    return this.couriersService.simulateCourierEvent(
      body.tracking_id,
      body.status,
      body.location,
      body.notes,
    );
  }
}

