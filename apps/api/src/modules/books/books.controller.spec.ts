import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { JwtModule, JwtService } from '@nestjs/jwt';
import { PassportModule } from '@nestjs/passport';
import { ConfigService } from '@nestjs/config';
import * as request from 'supertest';
import { BooksController } from './books.controller';
import { DatabaseService } from '../../common/database.service';
import { PrismaService } from '../../common/prisma.service';
import { JwtStrategy } from '../../common/jwt.strategy';

const TEST_JWT_SECRET = 'test_jwt_secret_for_books_e2e_spec_at_least_32_chars';

describe('BooksController - Flutter Post Ad Payload (e2e)', () => {
  let app: INestApplication;
  let jwtService: JwtService;
  let db: DatabaseService;
  let sellerToken: string;
  let validCategoryId: string;

  beforeAll(async () => {
    const prismaMock = { isConnected: false } as unknown as PrismaService;
    db = new DatabaseService(prismaMock);
    await db.onModuleInit();

    const categories = await db.getCategoriesTree();
    validCategoryId = categories[0].id;

    const moduleRef = await Test.createTestingModule({
      imports: [
        PassportModule.register({ defaultStrategy: 'jwt' }),
        JwtModule.register({
          secret: TEST_JWT_SECRET,
          signOptions: { expiresIn: '1h' },
        }),
      ],
      controllers: [BooksController],
      providers: [
        JwtStrategy,
        {
          provide: ConfigService,
          useValue: {
            get: (key: string) => (key === 'JWT_ACCESS_SECRET' ? TEST_JWT_SECRET : undefined),
          },
        },
        {
          provide: DatabaseService,
          useValue: db,
        },
      ],
    }).compile();

    app = moduleRef.createNestApplication();
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
        transformOptions: { enableImplicitConversion: true },
      }),
    );
    await app.init();

    jwtService = moduleRef.get(JwtService);
    sellerToken = jwtService.sign({
      sub: 'seller-user-uuid-1',
      phone: '+8801711111111',
      role: 'seller',
    });
  });

  afterAll(async () => {
    if (app) {
      await app.close();
    }
  });

  it('publishes a book using the exact Flutter PostAdScreen payload (author_name, lowercase condition, 3 photos)', async () => {
    const payload = {
      title_bn: 'চাঁদের পাহাড়',
      title_en: 'Chander Pahar',
      author_name: 'বিভূতিভূষণ বন্দ্যোপাধ্যায়',
      category_ids: [validCategoryId],
      price: 250,
      original_price: 380,
      condition: 'good',
      description: 'বইটির পাতা একদম পরিষ্কার, কোনো দাগ নেই।',
      is_rare: false,
      images: [
        '/uploads/boihat_books/photo1.jpg',
        '/uploads/boihat_books/photo2.jpg',
        '/uploads/boihat_books/photo3.jpg',
      ],
    };

    const res = await request(app.getHttpServer())
      .post('/books')
      .set('Authorization', `Bearer ${sellerToken}`)
      .send(payload);

    expect(res.status).toBe(201);
    expect(res.body.id).toBeDefined();
    expect(res.body.title_bn).toBe('চাঁদের পাহাড়');
    expect(res.body.author).toBeDefined();
    expect(res.body.author.name_bn).toBe('বিভূতিভূষণ বন্দ্যোপাধ্যায়');
    expect(res.body.images).toHaveLength(3);
    expect(res.body.categories).toHaveLength(1);
    expect(res.body.categories[0].id).toBe(validCategoryId);
  });

  it('rejects rare book with fewer than 5 photos (400)', async () => {
    const res = await request(app.getHttpServer())
      .post('/books')
      .set('Authorization', `Bearer ${sellerToken}`)
      .send({
        title_bn: 'দুর্লভ প্রথম সংস্করণ',
        title_en: 'Rare First Edition',
        author_name: 'রবীন্দ্রনাথ ঠাকুর',
        category_ids: [validCategoryId],
        price: 1500,
        condition: 'acceptable',
        description: '১৯৩০ সালের প্রথম সংস্করণ।',
        is_rare: true,
        images: [
          '/uploads/boihat_books/r1.jpg',
          '/uploads/boihat_books/r2.jpg',
          '/uploads/boihat_books/r3.jpg',
        ],
      });

    expect(res.status).toBe(400);
  });

  it('still supports web payload using author_id', async () => {
    const authors = await db.getAuthors();
    const res = await request(app.getHttpServer())
      .post('/books')
      .set('Authorization', `Bearer ${sellerToken}`)
      .send({
        title_bn: 'দেবী',
        title_en: 'Devi',
        author_id: authors[0].id,
        category_ids: [validCategoryId],
        price: 180,
        condition: 'like_new',
        description: 'খুব ভালো অবস্থায় আছে।',
        is_rare: false,
        images: [
          '/uploads/boihat_books/w1.jpg',
          '/uploads/boihat_books/w2.jpg',
          '/uploads/boihat_books/w3.jpg',
        ],
      });

    expect(res.status).toBe(201);
    expect(res.body.author_id).toBe(authors[0].id);
  });
});
