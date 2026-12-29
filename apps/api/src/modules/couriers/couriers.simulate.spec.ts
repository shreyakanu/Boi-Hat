import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { JwtModule, JwtService } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { ConfigService } from '@nestjs/config';
import * as request from 'supertest';
import { CouriersController } from './couriers.controller';
import { CouriersService } from './couriers.service';
import { PathaoCourierProvider } from './providers/pathao.provider';
import { SteadfastCourierProvider } from './providers/steadfast.provider';
import { RedxCourierProvider } from './providers/redx.provider';
import { DatabaseService } from '../../common/database.service';
import { PrismaService } from '../../common/prisma.service';
import { JwtStrategy } from '../../common/jwt.strategy';
import { ResponseInterceptor } from '../../common/response.interceptor';
import { CourierParcelStatus } from '@boi-hat/shared-types';

const TEST_JWT_SECRET = 'test_jwt_secret_for_courier_sim_spec_at_least_32_chars';

describe('POST /couriers/mock/simulate (e2e)', () => {
  let app: INestApplication;
  let jwtService: JwtService;
  let db: DatabaseService;
  let adminToken: string;
  let buyerToken: string;

  beforeAll(async () => {
    const prismaMock = { isConnected: false } as unknown as PrismaService;
    db = new DatabaseService(prismaMock);
    await db.onModuleInit();

    const moduleRef = await Test.createTestingModule({
      imports: [
        PassportModule.register({ defaultStrategy: 'jwt' }),
        JwtModule.register({
          secret: TEST_JWT_SECRET,
          signOptions: { expiresIn: '1h' },
        }),
      ],
      controllers: [CouriersController],
      providers: [
        CouriersService,
        PathaoCourierProvider,
        SteadfastCourierProvider,
        RedxCourierProvider,
        JwtStrategy,
        {
          provide: ConfigService,
          useValue: {
            get: (key: string, def?: any) =>
              key === 'JWT_ACCESS_SECRET' ? TEST_JWT_SECRET : def,
          },
        },
        {
          provide: DatabaseService,
          useValue: db,
        },
      ],
    }).compile();

    app = moduleRef.createNestApplication();
    app.useGlobalInterceptors(new ResponseInterceptor());
    await app.init();

    jwtService = moduleRef.get(JwtService);
    adminToken = jwtService.sign({
      sub: 'admin-user-uuid-1',
      phone: '+8801700000000',
      role: 'admin',
    });
    buyerToken = jwtService.sign({
      sub: 'buyer-user-uuid-1',
      phone: '+8801733333333',
      role: 'buyer',
    });
  });

  afterAll(async () => {
    if (app) {
      await app.close();
    }
  });

  it('rejects unauthenticated requests with 401', async () => {
    const res = await request(app.getHttpServer())
      .post('/couriers/mock/simulate')
      .send({
        tracking_id: 'PT-DHK-99281',
        status: CourierParcelStatus.PICKED_UP,
      });

    expect(res.status).toBe(401);
  });

  it('rejects non-admin (buyer) requests with 403', async () => {
    const res = await request(app.getHttpServer())
      .post('/couriers/mock/simulate')
      .set('Authorization', `Bearer ${buyerToken}`)
      .send({
        tracking_id: 'PT-DHK-99281',
        status: CourierParcelStatus.PICKED_UP,
      });

    expect(res.status).toBe(403);
  });

  it('returns standard { success: true, data: { parcel, message } } envelope for admin', async () => {
    const res = await request(app.getHttpServer())
      .post('/couriers/mock/simulate')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        tracking_id: 'PT-DHK-99281',
        status: CourierParcelStatus.IN_TRANSIT,
        location: 'Dhaka Central Hub',
      });

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toBeDefined();
    expect(res.body.data.parcel).toBeDefined();
    expect(res.body.data.parcel.tracking_id).toBe('PT-DHK-99281');
    expect(res.body.data.parcel.status).toBe(CourierParcelStatus.IN_TRANSIT);
    expect(typeof res.body.data.message).toBe('string');
    expect(res.body.data.message.length).toBeGreaterThan(0);
  });

  it('rejects simulate requests with 403 when NODE_ENV=production', async () => {
    const prevEnv = process.env.NODE_ENV;
    process.env.NODE_ENV = 'production';
    try {
      const res = await request(app.getHttpServer())
        .post('/couriers/mock/simulate')
        .set('Authorization', `Bearer ${adminToken}`)
        .send({
          tracking_id: 'PT-DHK-99281',
          status: CourierParcelStatus.DELIVERED,
        });

      expect(res.status).toBe(403);
    } finally {
      process.env.NODE_ENV = prevEnv;
    }
  });
});
